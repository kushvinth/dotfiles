{ config, ... }:
let
  inherit (config.flake.modules) darwin homeManager nixos;
in
{
  flake.modules.generic.homeManagerIntegration =
    { user, ... }:
    {
      home-manager = {
        useGlobalPkgs = true;
        useUserPackages = true;
        backupFileExtension = "hm-bak";
        extraSpecialArgs = {
          inherit user;
        };
        sharedModules = [
          homeManager.base
        ];
        users.${user} = {
          home = {
            username = user;
            homeDirectory = "/Users/${user}";
            stateVersion = "24.11";
          };
        };
      };
    };

  flake.modules.darwin.base = {
    imports = [
      config.flake.modules.generic.homeManagerIntegration
      darwin.aliases
      darwin.apps
      darwin.backup
      darwin.defaults
      darwin.fonts
      darwin.homebrew
      darwin.nix
      darwin.security
      darwin.services
      darwin.sops
      darwin.tailscale
      darwin.zsh
    ];
  };

  flake.modules.nixos.base = {
    imports = [
      nixos.headless
      nixos.nix
      nixos.openssh
      nixos.pipewire
      nixos.power
      nixos.sops
      nixos.tailscale
    ];
  };

  flake.modules.homeManager.linux = {
    imports = [
      homeManager.base
      homeManager.linuxNix
    ];
    # macOS gets the syncthing-app cask instead (homebrew.nix)
    services.syncthing.enable = true;
  };

  flake.modules.homeManager.base = {
    imports = [
      homeManager.aliases
      homeManager.bat
      homeManager.completions
      homeManager.direnv
      homeManager.dotfiles
      homeManager.eza
      homeManager.fzf
      homeManager.git
      homeManager.lazydocker
      homeManager.lazygit
      homeManager.nix-index
      homeManager.packages
      homeManager.secrets
      homeManager.setup
      homeManager.ssh
      homeManager.starship
      homeManager.zellij
      homeManager.zoxide
      homeManager.zsh
    ];
  };
}
