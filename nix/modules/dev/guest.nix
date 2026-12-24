# The `dev` microVM guest (nixosConfigurations.dev-guest), one closure for
# every project. Built with microvm.nix (kernel, initrd, erofs store image),
# launched by devctl (devctl.sh) with vfkit on the Mac. Everything per-project
# (shares, volume, MAC, sockets) is a devctl argument, never part of this
# closure, so a new project never triggers a Linux build. See README.md.
{
  config,
  dotfilesLib,
  ...
}:
{
  configurations.nixos.dev-guest.module = {
    imports = [ ./_guest/default.nix ];
    _module.args.dotfilesLib = dotfilesLib;
  };

  flake.checks.aarch64-linux =
    let
      guest = config.flake.nixosConfigurations.dev-guest.config;
    in
    {
      dev-guest = guest.system.build.toplevel;
      dev-guest-store = guest.microvm.storeDisk;
    };
}
