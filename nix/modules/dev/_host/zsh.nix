{ lib, pkgs, ... }:
let
  devctlExe = lib.getExe pkgs.devctl;
in
{
  home-manager.sharedModules = [
    (
      { config, ... }:
      let
        zellijExe = lib.getExe config.programs.zellij.finalPackage;
      in
      {
        programs.zsh.initContent = lib.mkOrder 1150 ''
          # dev: one vfkit microVM per project (nix/modules/dev, README.md there).
          # `dev` finds the project (git root, or $PWD) and hands it to devctl, which
          # boots the project's VM if needed (same NixOS closure for every project) and
          # attaches zellij over SSH on vsock. The VM sees only the project, a fresh
          # copy of the git-tracked dotfiles, and its own /persist volume; pf on the
          # Mac blocks it from the LAN, Tailscale and the Mac.
          #   dev                    boot what's needed, open zellij
          #   dev stop|start|status|destroy|logs|sync   this project's VM
          #   dev ls                 every project's VM
          #   dev forward 3000       guest port 3000 on http://localhost:3000 (-d PORT: stop)
          function dev {
            local src br rc=0
            src=$(git rev-parse --show-toplevel 2>/dev/null) || src=$PWD
            src=''${src:A}
            case $1 in
              stop | start | status | destroy | logs | sync) ${devctlExe} "$1" --src "$src" || rc=$? ;;
              ls | sessions) ${devctlExe} "$1" || rc=$? ;;
              forward) ${devctlExe} forward --src "$src" "''${@:2}" || rc=$? ;;
              ''' | enter)
                br=$(git -C "$src" branch --show-current 2>/dev/null)
                ${devctlExe} enter --src "$src" ''${br:+--branch "$br"} || rc=$?
                ;;
              *) echo "usage: dev [stop|start|status|destroy|logs|sync|ls|forward [LOCAL:]PORT...|forward -d [PORT...]]" >&2; return 2 ;;
            esac
            _devvm_git_guard # this project may have just become a guest project
            return $rc
          }

          # Git guard. A guest can write its project's .git/config and .git/hooks, and
          # git on the Mac would run core.fsmonitor and hooks from there. Inside a
          # project devctl has run (~/.local/state/devvm/*/src), every git started
          # from this shell (lazygit too, unlike an alias) gets core.fsmonitor=false
          # and core.hooksPath=/dev/null via GIT_CONFIG_COUNT, which beats .git/config
          # (a global gitconfig would not). Elsewhere your hooks run as usual.
          #
          # Not covered: filters, core.pager, core.sshCommand, diff.external and
          # aliases from .git/config, and `git -C <project>` from outside it; devctl
          # warns when a guest changed .git/config or hooks.
          function _devvm_git_guard {
            local f s here=''${PWD:A} inside=0
            for f in ~/.local/state/devvm/dev-*/src(N); do
              s=$(<$f)
              [[ -n $s && ( $here == $s || $here == $s/* ) ]] && { inside=1; break; }
            done
            if (( inside )); then
              export GIT_CONFIG_COUNT=2 \
                GIT_CONFIG_KEY_0=core.fsmonitor GIT_CONFIG_VALUE_0=false \
                GIT_CONFIG_KEY_1=core.hooksPath GIT_CONFIG_VALUE_1=/dev/null
            elif [[ $GIT_CONFIG_KEY_1 == core.hooksPath && $GIT_CONFIG_VALUE_1 == /dev/null ]]; then
              unset GIT_CONFIG_COUNT GIT_CONFIG_KEY_0 GIT_CONFIG_VALUE_0 GIT_CONFIG_KEY_1 GIT_CONFIG_VALUE_1
            fi
          }
          autoload -Uz add-zsh-hook
          add-zsh-hook chpwd _devvm_git_guard
          _devvm_git_guard

          # zellij on the Mac also lists the live sessions inside running `dev` VMs
          # (marked [dev: ID]); `zellij attach NAME` opens one when no Mac session has
          # that name. Asks the VMs only for ls, or attach to a name the Mac lacks.
          # Plain `zellij` attaches to (or creates) a session named after the current
          # directory instead of a random one, plus @branch inside a git repo.
          function _dev_sessions {
            ${devctlExe} sessions 2>/dev/null
          }
          function zellij {
            local -a devs
            local l name
            case $1 in
              ''')
                local br=$(git branch --show-current 2>/dev/null)
                zellij attach -c "''${PWD:t}''${br:+@''${br//\//-}}" # via the attach case below
                ;;
              ls | list-sessions)
                ${zellijExe} "$@"
                devs=("''${(@f)$(_dev_sessions)}")
                for l in $devs; do [[ -n $l ]] && print -r -- "''${''${l#* }% } [dev: ''${l%% *}]"; done
                ;;
              a | attach)
                name=''${''${(M)@[2,-1]:#[^-]*}[1]} # first non-option arg: -c/-b may come after the name
                local -i create=$(( ''${@[(I)-c]} || ''${@[(I)--create]} ))
                if [[ -n $name ]] && ! ${zellijExe} list-sessions -s 2>/dev/null | grep -qx -- "$name"; then
                  devs=("''${(@f)$(_dev_sessions)}")
                  for l in $devs; do
                    [[ ''${''${l#* }%% *} == "$name" ]] || continue
                    ${devctlExe} attach "''${l%% *}" "$name"
                    return
                  done
                  # Inside zellij, attaching nests a session; create it in the background
                  # here, then switch this client to it below.
                  [[ -n $ZELLIJ ]] && (( create )) && ${zellijExe} attach -b -c "$name" >/dev/null 2>&1
                fi
                if [[ -n $ZELLIJ && -n $name ]]; then
                  ${zellijExe} action switch-session "$name"
                  return
                fi
                ${zellijExe} "$@"
                ;;
              *) ${zellijExe} "$@" ;;
            esac
          }
        '';
      }
    )
  ];
}
