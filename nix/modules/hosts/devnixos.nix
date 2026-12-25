{
  config,
  inputs,
  lib,
  ...
}:
let
  inherit (config.flake.modules) homeManager nixos;
in
{
  configurations.nixos.devnixos.module =
    { pkgs, ... }:
    {
      imports = [
        nixos.base
        # Headless agent server: add `nixos.desktop` back for Hyprland, SDDM and audio.
        ./_devnixos-hardware.nix
        inputs.home-manager.nixosModules.home-manager
      ];

      nixpkgs.hostPlatform = "x86_64-linux";
      networking.hostName = "devnixos";

      boot.loader.systemd-boot = {
        enable = true;
        configurationLimit = 10;
      };
      boot.loader.efi.canTouchEfiVariables = true;

      networking.networkmanager.enable = true;

      # Lives in the desktop module (_hyprland/intel.nix), but this closed laptop still needs it.
      services.thermald.enable = true;

      # The desktop module brought fonts too; screenshots and PDFs that agents render here still need them.
      fonts.enableDefaultPackages = true;

      time.timeZone = "Asia/Kolkata";
      i18n.defaultLocale = "en_IN";
      i18n.extraLocaleSettings = {
        LC_ADDRESS = "en_IN";
        LC_IDENTIFICATION = "en_IN";
        LC_MEASUREMENT = "en_IN";
        LC_MONETARY = "en_IN";
        LC_NAME = "en_IN";
        LC_NUMERIC = "en_IN";
        LC_PAPER = "en_IN";
        LC_TELEPHONE = "en_IN";
        LC_TIME = "en_IN";
      };

      users.users.kushvinth = {
        isNormalUser = true;
        description = "kushvinth";
        extraGroups = [
          "networkmanager"
          "wheel"
        ];
        initialPassword = "123";
        shell = pkgs.zsh;
        linger = true;
        openssh.authorizedKeys.keys = [
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICbpuSKVm94Jrl0JJ1CopyLziYSx0+iXurPPYlqhrVrZ MacbookPro@MacBook-Pro.local"
        ];
        packages = with pkgs; [
          # opencode at locked 4fe25e12 triggers a source build of nodejs-24;
          # install via `nix profile add github:anomalyco/opencode` or bump flake.lock.
          tailscale
        ];
      };

      home-manager = {
        useGlobalPkgs = true;
        useUserPackages = true;
        backupFileExtension = "hm-bak";
        extraSpecialArgs = {
          inherit inputs;
          user = "kushvinth";
        };
        users.kushvinth = {
          imports = [
            homeManager.base
          ];
          dotfiles.packages = {
            dev.enable = false;
            gui.enable = false;
          };
          home = {
            username = "kushvinth";
            homeDirectory = "/home/kushvinth";
            stateVersion = "24.11";
            packages = with pkgs; [
              gh
              rtk
            ];
          };
          programs.git.settings.user = {
            name = "kushvinth";
            email = "kushvinth.m@gmail.com";
          };
        };
      };

      system.stateVersion = "26.11";
    };
}
