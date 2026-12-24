# Shared Nix settings for Linux (Home Manager standalone).
{ dotfilesLib, ... }:
{
  flake.modules.homeManager.linuxNix =
    { pkgs, ... }:
    {
      nixpkgs.config.allowUnfree = true;
      nix.package = pkgs.nix;
      nix.settings = dotfilesLib.nixSettings;
    };
}
