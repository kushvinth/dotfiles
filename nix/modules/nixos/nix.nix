{ dotfilesLib, inputs, ... }:
{
  flake.modules.nixos.nix = {
    imports = [
      inputs.nix-index-database.nixosModules.nix-index
    ];

    nixpkgs.config.allowUnfree = true;

    programs.zsh = {
      enable = true;
      enableGlobalCompInit = false;
    };
    programs.nh.enable = true;
    programs.nix-ld.enable = true;
    programs.nix-index.enable = true;
    programs.nix-index-database.comma.enable = true;

    nix = {
      settings = dotfilesLib.nixSettings // {
        trusted-users = [
          "root"
          "@wheel"
        ];
        auto-optimise-store = true;
      };
      gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 14d";
      };
      registry.nixpkgs.to = {
        type = "path";
        path = "${inputs.nixpkgs}";
      };
    };
  };
}
