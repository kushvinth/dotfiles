{
  flake.modules.homeManager.zsh =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      isDarwin = pkgs.stdenv.hostPlatform.isDarwin;
    in
    {
      # PATH, NIX_PROFILES, ZDOTDIR etc. come from nix-darwin's /etc/zshenv
      # (set-environment + programs.zsh.shellInit in nix/modules/darwin/system.nix).
      home.sessionVariables = {
        EDITOR = "nvim";
        VISUAL = "nvim";
        NH_FLAKE = "${config.dotfiles.repoRoot}/nix";
      };

      home.packages = [
        (if isDarwin then pkgs.ghostty-bin.terminfo else pkgs.ghostty.terminfo)
      ];

      home.sessionPath = [
        "$HOME/.local/bin"
        "$HOME/.opencode/bin"
        "$HOME/.cargo/bin"
        "$HOME/.magnitude/bin"
        "/usr/local/sbin"
        "$HOME/.lmstudio/bin"
      ];

      xdg.cacheFile."zsh/.keep".text = "";

      programs.zsh = {
        enable = true;
        dotDir = "${config.xdg.configHome}/zsh";

        # Preserve Oh My Zsh history defaults
        history = {
          size = 10000;
          save = 10000;
          ignoreDups = true;
          ignoreSpace = true;
          share = true;
        };

        sessionVariables = {
          # Skip nix-darwin's /etc/zshrc (its compinit clashes with oh-my-zsh's).
          # /etc/zshenv still runs, so nix env/fpath are intact.
          NOSYSZSHRC = 1;
          # Nix store completion paths are immutable; skipping compaudit saves ~29ms per shell.
          ZSH_DISABLE_COMPFIX = "true";
          ZSH_COMPDUMP = "${config.xdg.cacheHome}/zsh/.zcompdump";
        };

        oh-my-zsh = {
          enable = true;
          theme = "";
          plugins = [
            "git"
            "sudo"
            "man"
            "colored-man-pages"
          ];
          # No compinit here: oh-my-zsh runs it (into $ZSH_COMPDUMP); a second one cost ~0.05 s per shell.
          extraConfig = ''
            # zsh-autocomplete must load before oh-my-zsh
            #[[ -r "$ZSH_CUSTOM/plugins/zsh-autocomplete/zsh-autocomplete.plugin.zsh" ]] &&
            #  source "$ZSH_CUSTOM/plugins/zsh-autocomplete/zsh-autocomplete.plugin.zsh"
          '';
        };

        plugins = [
          {
            name = "forgit";
            src = pkgs.zsh-forgit;
            file = "share/zsh/zsh-forgit/forgit.plugin.zsh";
          }
          {
            name = "you-should-use";
            src = pkgs.zsh-you-should-use;
            file = "share/zsh/plugins/you-should-use/you-should-use.plugin.zsh";
          }
        ];

        # zsh-syntax-highlighting must load after oh-my-zsh
        syntaxHighlighting.enable = true;

        initContent = lib.mkMerge [
          (lib.mkOrder 545 ''
            : "''${ZDOTDIR:=$HOME/.config/zsh}"

            # Keep secret-looking assignments out of ~/.config/zsh/.zsh_history and out of
            # phone pushes (_longcmd_precmd). zsh 5.9 has no HIST_IGNORE parameter, so use
            # the zshaddhistory hook (return 1 = don't save).
            _secretish() { [[ $1 == *(API_KEY|TOKEN|PASSWORD|PASSPHRASE|SECRET)=* || $1 == *(sk-|ghp_|gho_|github_pat_|xox[bap]-|AKIA|hf_|Bearer )* ]]; }
            zshaddhistory() {
              emulate -L zsh
              _secretish "$1" && return 1
              return 0
            }
          '')

          (lib.mkOrder 550 ''
            # Inline completion menu
            zstyle ':completion:*' menu select
            zstyle ':completion:*' completer _expand _complete _ignored _approximate
            zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}' 'r:|[._-]=* r:|=*' 'l:|=* r:|=*'
          '')

          (lib.mkOrder 575 ''
            # Drop missing fpath entries (stale HM store links, removed Intel Homebrew completions, etc.).
            # shellcheck disable=SC2296,SC1036
            fpath=(''${^fpath}(N))
          '')

          (lib.mkOrder 1150 ''
            # Shell — reload config by exec'ing zsh (sourcing .zshrc inside a function
            # triggers local scope for HM's `typeset -U path`, wiping PATH).
            zshrc() {
              exec "''${commands[zsh]:-zsh}"
            }
          '')
        ];
      };
    };
}
