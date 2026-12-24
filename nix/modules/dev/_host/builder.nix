{
  devGuest,
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.devvm;
  g = devGuest.config;
  # What devctl passes vfkit (lib/runners/vfkit.nix in microvm.nix). The
  # cmdline names the toplevel and closure registration, which live inside
  # the store image: dropping their context keeps the guest closure off the
  # Mac, which only gets the kernel, initrd and erofs image.
  bootEnv = pkgs.writeText "dev-guest.env" ''
    KERNEL=${g.microvm.kernel.out}/${g.microvm.kernel.target}
    INITRD=${g.microvm.initrdPath}
    CMDLINE=${lib.escapeShellArg (builtins.unsafeDiscardStringContext (lib.concatStringsSep " " g.microvm.kernelParams))}
    STOREDISK=${g.microvm.storeDisk}
  '';
in
{
  options.devvm.guestBootEnv = lib.mkOption {
    type = lib.types.package;
    default = bootEnv;
    defaultText = lib.literalMD "kernel, initrd, cmdline and store disk of `nixosConfigurations.dev-guest`";
    description = ''
      Env file devctl reads (KERNEL, INITRD, CMDLINE, STOREDISK). CI swaps in
      a stub, because macOS runners can't build the Linux guest.
    '';
  };

  config = {
    # Builds the aarch64-linux guest on darwin-rebuild. Ephemeral: a fresh
    # builder VM every start, nothing kept between builds.
    nix.linux-builder = {
      enable = true;
      ephemeral = true;
      maxJobs = 4;
      config.virtualisation = {
        darwin-builder.memorySize = 8192;
        # The guest closure (~7.5 GiB) plus its erofs image (~3.6 GiB) don't
        # fit the default 20 GiB: the builder's auto-GC then deletes store
        # paths mkfs.erofs is still packing, and the store disk build fails
        # at random. Sparse, and wiped on every start (ephemeral).
        darwin-builder.diskSize = 81920;
        cores = 6;
      };
    };

    environment.systemPackages = [
      pkgs.vfkit
      pkgs.socat
      pkgs.devctl
    ];
    environment.etc."devvm/guest.env".source = cfg.guestBootEnv;
  };
}
