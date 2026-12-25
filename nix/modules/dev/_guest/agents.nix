{ lib, pkgs, ... }:
let
  home = "/home/dev";

  managedSettings = {
    sandbox.enabled = false;
    permissions.defaultMode = "bypassPermissions";
    skipDangerousModePermissionPrompt = true;
  };

  claudeSync = pkgs.writeShellApplication {
    name = "dev-claude-sync";
    runtimeInputs = with pkgs; [
      jq
      coreutils
      procps
      gnused
    ];
    text = ''
      dir=''${CLAUDE_CONFIG_DIR:-$HOME/.claude}
      src=$HOME/.dots/dot-config/claude/settings.json
      if [ -r "$src" ] && [ -d "$dir" ]; then
        jq 'del(.permissions.ask) | if (.env.ANTHROPIC_BASE_URL // "" | test("^https?://(127\\.0\\.0\\.1|localhost)(:|/)")) then del(.env.ANTHROPIC_BASE_URL, .env.CLAUDE_CODE_ENABLE_GATEWAY_MODEL_DISCOVERY) | if .env == {} then del(.env) else . end else . end' "$src" >"$dir/settings.json.tmp" &&
          mv -f "$dir/settings.json.tmp" "$dir/settings.json"
      fi
      json=$dir/.claude.json
      if [ -s "$json" ] && ! pgrep -u "$(id -u)" '^\.?claude(-wrapped)?$' >/dev/null &&
        ! jq -e '.projects["/workspace"].hasTrustDialogAccepted' "$json" >/dev/null; then
        jq '.projects["/workspace"].hasTrustDialogAccepted = true' "$json" >"$json.tmp" &&
          chmod 600 "$json.tmp" && mv -f "$json.tmp" "$json"
      fi

      agents=$HOME/.agents/skills
      if [ -d "$agents" ] && [ -d "$dir" ]; then
        tmp=$(mktemp -d "$dir/.skills.XXXXXX")
        for s in "$agents"/*/; do
          s=''${s%/}
          if [ -f "$s/SKILL.md" ]; then ln -s "$s" "$tmp/''${s##*/}"; fi
        done
        for f in "$agents"/gstack/*/SKILL.md; do
          [ -f "$f" ] || continue
          name=$(sed -n 's/^name:[[:space:]]*//p' "$f" | head -n 1 | tr -d "\"' ")
          if [ -n "$name" ] && [ ! -e "$tmp/$name" ]; then ln -s "''${f%/SKILL.md}" "$tmp/$name"; fi
        done
        rm -rf "$dir/skills.old"
        if [ -e "$dir/skills" ] || [ -L "$dir/skills" ]; then mv "$dir/skills" "$dir/skills.old"; fi
        mv "$tmp" "$dir/skills"
        rm -rf "$dir/skills.old"
      fi
    '';
  };

  sessionInit = pkgs.writeShellApplication {
    name = "dev-session-init";
    runtimeInputs = [
      pkgs.git
      claudeSync
    ];
    text = ''
      if [ -n "''${GIT_AUTHOR_NAME:-}" ]; then git config --global user.name "$GIT_AUTHOR_NAME"; fi
      if [ -n "''${GIT_AUTHOR_EMAIL:-}" ]; then git config --global user.email "$GIT_AUTHOR_EMAIL"; fi
      dev-claude-sync || true
    '';
  };
in
{
  environment.systemPackages = [
    claudeSync
    sessionInit
  ];

  environment.variables = {
    CLAUDE_CONFIG_DIR = "${home}/.claude";
    UV_PROJECT_ENVIRONMENT = ".venv-linux";
    PLAYWRIGHT_BROWSERS_PATH = "${pkgs.playwright-driver.browsers}";
    PLAYWRIGHT_SKIP_VALIDATE_HOST_REQUIREMENTS = "true";
  };

  environment.etc."claude-code/managed-settings.json".text = builtins.toJSON managedSettings;
  environment.etc."claude-code/CLAUDE.md".source = ../guest-AGENTS.md;

  systemd.tmpfiles.rules =
    map (f: "L+ ${home}/.claude/${f} - - - - ${home}/.dots/dot-config/claude/${f}") [
      "CLAUDE.md"
      "statusline.sh"
      "hooks"
    ]
    ++ [
      "L+ ${home}/.codex/AGENTS.md - - - - /etc/claude-code/CLAUDE.md"
    ];

  systemd.services.dev-claude-sync = {
    description = "Claude settings from the dotfiles";
    wantedBy = [ "multi-user.target" ];
    unitConfig.RequiresMountsFor = "${home}/.claude ${home}/.dots ${home}/.agents";
    environment = {
      HOME = home;
      CLAUDE_CONFIG_DIR = "${home}/.claude";
    };
    serviceConfig = {
      Type = "oneshot";
      User = "dev";
      Group = "users";
      ExecStart = lib.getExe claudeSync;
    };
  };
}
