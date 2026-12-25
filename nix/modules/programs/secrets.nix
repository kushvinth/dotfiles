{
  flake.modules.homeManager.secrets =
    {
      config,
      lib,
      pkgs,
      osConfig ? null,
      ...
    }:
    let
      isDarwin = pkgs.stdenv.hostPlatform.isDarwin;
      hasSystemSops = osConfig != null && (osConfig ? sops);

      repoRoot = config.dotfiles.repoRoot;
      apiFile = "${repoRoot}/nix/secrets/api.yaml";
      sshFile = "${repoRoot}/nix/secrets/ssh.yaml";
      keyFile = "/var/lib/sops-nix/key.txt";

      sudoBin = if !isDarwin && hasSystemSops then "/run/wrappers/bin/sudo" else "/usr/bin/sudo";
      catBin = "${pkgs.coreutils}/bin/cat";

      sopsRun = pkgs.writeShellApplication {
        name = "sops-run";
        runtimeInputs = [
          pkgs.sops
          pkgs.age
          pkgs.jq
          pkgs.openssh
          pkgs.coreutils
        ];
        text = ''
          set -euo pipefail

          usage() {
            echo "usage: sops-run [--env] [--ssh] -- <cmd> [args...]" >&2
            echo "       sops-run --ssh-agent" >&2
            echo "       sops-run --dotenv [VAR...]" >&2
            echo "       sops-run --sops <sops-args...>" >&2
            exit 2
          }

          load_env=0
          load_ssh=0
          mode="run"
          while [ $# -gt 0 ]; do
            case "$1" in
              --env) load_env=1; shift ;;
              --ssh) load_ssh=1; shift ;;
              --ssh-agent) mode="ssh-agent"; shift; break ;;
              --dotenv) mode="dotenv"; shift; break ;;
              --sops) mode="sops"; shift; break ;;
              --) shift; break ;;
              *) usage ;;
            esac
          done

          case "$mode" in
            run)
              [ $# -gt 0 ] || usage
              [ "$load_env" -eq 1 ] || [ "$load_ssh" -eq 1 ] || usage
              ;;
            sops)
              [ $# -gt 0 ] || usage
              ;;
            ssh-agent)
              [ $# -eq 0 ] || usage
              ;;
          esac

          load_ssh_agent() {
            [ -r ${lib.escapeShellArg sshFile} ] || {
              echo "sops-run: missing ${sshFile}" >&2
              return 1
            }
            local ssh_json loaded priv
            ssh_json=$(SOPS_AGE_KEY="$age_key" sops -d --output-type json ${lib.escapeShellArg sshFile})
            eval "$(ssh-agent -s)" >/dev/null
            trap 'ssh-agent -k >/dev/null 2>&1 || true' EXIT INT TERM

            loaded=0
            while IFS= read -r -d "" priv; do
              printf '%s\n' "$priv" | ssh-add -q -
              loaded=$((loaded + 1))
            done < <(
              jq -j '
                to_entries[]
                | select(.key != "sops" and (.value | type == "string") and (.value | startswith("-----BEGIN ")))
                | "\(.value)\u0000"
              ' <<<"$ssh_json"
            )
            unset ssh_json

            if [ "$loaded" -eq 0 ]; then
              echo "sops-run: no SSH private keys found in ${sshFile}" >&2
              return 1
            fi
          }

          # Prompt directly in the user's tty (Touch ID on macOS, password on Linux).
          # Never export SOPS_AGE_KEY so child processes cannot decrypt secrets directly.
          # Do not pre-check keyFile as the unprivileged user (/var/lib/sops-nix is 0700 root).
          age_key=$(${sudoBin} -k ${catBin} ${lib.escapeShellArg keyFile})

          if [ "$mode" = "sops" ]; then
            SOPS_AGE_KEY="$age_key" exec sops "$@"
          fi

          if [ "$mode" = "ssh-agent" ]; then
            load_ssh_agent
            unset age_key
            # Hand the agent over to the caller's shell (caller cleans it up on zshexit).
            trap - EXIT INT TERM
            printf 'export SSH_AUTH_SOCK=%q\nexport SSH_AGENT_PID=%q\n' "$SSH_AUTH_SOCK" "$SSH_AGENT_PID"
            exit 0
          fi

          if [ "$mode" = "dotenv" ]; then
            json=$(SOPS_AGE_KEY="$age_key" sops -d --output-type json ${lib.escapeShellArg apiFile})
            unset age_key
            if [ $# -eq 0 ]; then
              jq -r 'to_entries[] | select(.key != "sops") | "export \(.key)=\(.value | @sh)"' <<<"$json"
            else
              jq -r --args '
                ($ARGS.positional) as $wanted
                | to_entries[]
                | select(.key as $k | $wanted | index($k))
                | "export \(.key)=\(.value | @sh)"
              ' "$@" <<<"$json"
            fi
            exit 0
          fi

          if [ "$load_env" -eq 1 ]; then
            [ -r ${lib.escapeShellArg apiFile} ] || {
              echo "sops-run: missing ${apiFile}" >&2
              exit 1
            }
            json=$(SOPS_AGE_KEY="$age_key" sops -d --output-type json ${lib.escapeShellArg apiFile})
            while IFS= read -r -d "" k && IFS= read -r -d "" v; do
              export "$k=$v"
            done < <(jq -j 'to_entries[] | select(.key != "sops" and (.value | type == "string")) | "\(.key)\u0000\(.value)\u0000"' <<<"$json")
            unset json
          fi

          if [ "$load_ssh" -eq 1 ]; then
            load_ssh_agent
          else
            # Never pass an unlocked shell's ssh-agent to API-key tools like opencode.
            unset SSH_AUTH_SOCK SSH_AGENT_PID
          fi

          unset age_key
          status=0
          "$@" || status=$?
          exit "$status"
        '';
      };
    in
    {
      options.dotfiles.sops.package = lib.mkOption {
        type = lib.types.package;
        default = sopsRun;
        description = "The sops-run wrapper package for on-demand secret and shell-scoped SSH injection.";
      };

      config = {
        home.packages = with pkgs; [
          sops
          age
          ssh-to-age
          sopsRun
        ];

        programs.zsh = {
          shellAliases = {
            opencode = "sops-run --env -- opencode";
            borg = "sops-run --env -- borg";
            heroku = "sops-run --env -- heroku";
            rclone = "sops-run --env --ssh -- rclone";
          };

          initContent = lib.mkOrder 545 ''
            _sops_ssh_cleanup() {
              if [[ -n ''${_SOPS_SSH_AGENT_PID:-} ]]; then
                kill "$_SOPS_SSH_AGENT_PID" 2>/dev/null || true
                unset _SOPS_SSH_AGENT_PID
              fi
            }

            # Unlock SSH once for the lifetime of this interactive shell; killed on exit.
            ssh-unlock() {
              _sops_ssh_cleanup
              local agent_env
              agent_env=$(command sops-run --ssh-agent) || return $?
              eval "$agent_env"
              _SOPS_SSH_AGENT_PID=$SSH_AGENT_PID
              autoload -Uz add-zsh-hook
              add-zsh-hook zshexit _sops_ssh_cleanup
            }

            _with_shell_ssh() {
              if [[ -z ''${_SOPS_SSH_AGENT_PID:-} ]] || ! kill -0 "$_SOPS_SSH_AGENT_PID" 2>/dev/null; then
                ssh-unlock || return $?
              fi
              "$@"
            }

            ssh()   { _with_shell_ssh command ssh "$@"; }
            scp()   { _with_shell_ssh command scp "$@"; }
            sftp()  { _with_shell_ssh command sftp "$@"; }
            rsync() { _with_shell_ssh command rsync "$@"; }
            with-ssh() { _with_shell_ssh "$@"; }

            # Optional explicit shell-level env unlock (e.g. `sops-unlock OPENAI_API_KEY`)
            sops-unlock() {
              eval "$(command sops-run --dotenv "$@")"
            }
          '';
        };
      };
    };
}
