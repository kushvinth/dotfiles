{ dotfilesLib, ... }:
{
  flake.modules.darwin.nix =
    { pkgs, user, ... }:
    {
      nixpkgs.config.allowUnfree = true;

      nix.settings = dotfilesLib.nixSettings;

      nix.linux-builder = {
        enable = true;
        systems = [ "aarch64-linux" ];
      };

      # Base tools available to root and system scripts (e.g. sketchybar)
      environment.systemPackages = with pkgs; [
        bash
        coreutils
        zsh
        blueutil
        curl
        gh
        git
        jq
        python3
        rolock
        fzf
        nix-zsh-completions
      ];

      programs.nh = {
        enable = true;
        flake = "/Users/${user}/dotfiles/nix";
      };
      # Override host lookup (macaroon != MacbookPro) so bare `nh darwin switch` works.
      environment.variables.NH_DARWIN_FLAKE = "/Users/${user}/dotfiles/nix#MacbookPro";

      programs.zsh.enable = true;
      programs.zsh.shellInit = ''
        export ZDOTDIR="$HOME/.config/zsh"
      '';
      programs.zsh.enableCompletion = false;

      programs.nix-index.enable = true;
      programs.nix-index-database.comma.enable = true;

      nix.gc = {
        automatic = true;
        interval = {
          Weekday = 0;
          Hour = 3;
          Minute = 0;
        };
        options = "--delete-older-than 14d";
      };
      nix.optimise = {
        automatic = true;
        interval = {
          Weekday = 0;
          Hour = 4;
          Minute = 0;
        };
      };
    };
}
