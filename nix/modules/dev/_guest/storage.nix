{
  config,
  lib,
  pkgs,
  ...
}:
let
  home = "/home/dev";
  # /persist/<dir> → ~/<path>, owned by dev. Everything else is RAM and gone at the next boot.
  persistBinds = {
    cache = ".cache";
    go = "go";
    cargo = ".cargo";
    share = ".local/share";
    npm = ".npm";
    claude = ".claude";
    codex = ".codex";
    gh = ".config/gh";
    state = ".local/state";
    history = ".history";
  };
  # Read-only config from the per-launch dotfiles copy (devctl).
  dotsBinds = {
    "dot-config/zsh" = ".config/zsh";
    "dot-config/nvim" = ".config/nvim";
    "dot-config/starship" = ".config/starship";
    "dot-config/lazygit" = ".config/lazygit";
    "dot-agents" = ".agents";
  };
  virtiofs = tag: extra: {
    device = tag;
    fsType = "virtiofs";
    options = [
      "nofail"
      "x-systemd.after=systemd-modules-load.service"
    ]
    ++ extra;
  };
in
{
  microvm = {
    # devctl reproduces lib/runners/vfkit.nix and passes per-project shares, volume, MAC and sockets.
    hypervisor = "vfkit";
    vcpu = 4;
    mem = 4096;
    storeOnDisk = true;
    storeDiskType = "erofs";
    writableStoreOverlay = "/persist/nix-rw";
    shares = [ ];
    volumes = [ ];
    interfaces = [ ];
  };

  fileSystems = lib.mkMerge [
    {
      "/persist" = {
        device = "/dev/vdb";
        fsType = "ext4";
        autoFormat = true;
        neededForBoot = true;
      };
      "/workspace" = virtiofs "workspace" [ ];
      "${home}/.dots" = virtiofs "dots" [ "ro" ];
      "/mnt/exchange" = virtiofs "exchange" [ ];
    }
    (lib.mapAttrs' (
      dir: path:
      lib.nameValuePair "${home}/${path}" {
        device = "/persist/${dir}";
        fsType = "none";
        options = [
          "bind"
          "x-systemd.requires=dev-persist-dirs.service"
          "x-systemd.after=dev-persist-dirs.service"
        ];
      }
    ) persistBinds)
    (lib.mapAttrs' (
      src: path:
      lib.nameValuePair "${home}/${path}" {
        device = "${home}/.dots/${src}";
        fsType = "none";
        options = [
          "bind"
          "ro"
          "nofail"
        ];
      }
    ) dotsBinds)
  ];

  systemd.services.dev-persist-dirs = {
    description = "Create the per-project persistent directories";
    unitConfig = {
      DefaultDependencies = false;
      RequiresMountsFor = "/persist";
    };
    before = [ "local-fs.target" ];
    wantedBy = [ "local-fs.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      for d in ${lib.concatStringsSep " " (lib.attrNames persistBinds)}; do
        install -d -o 501 -g 100 -m 0700 "/persist/$d"
      done
      install -d -o root -g root -m 0700 /persist/ssh
      install -d -o root -g root -m 0755 /persist/nix-build
    '';
    path = [ pkgs.coreutils ];
  };

  # Persist the nix db on /persist so store overlay paths survive reboot.
  boot.postBootCommands = lib.mkForce "";
  systemd.services.dev-nix-db = {
    description = "Persistent nix database on /persist";
    unitConfig = {
      DefaultDependencies = false;
      RequiresMountsFor = "/persist /nix/store";
    };
    after = [
      "local-fs.target"
      "dev-persist-dirs.service"
    ];
    requires = [ "dev-persist-dirs.service" ];
    before = [
      "systemd-tmpfiles-setup.service"
      "sysinit.target"
      "nix-daemon.socket"
      "nix-daemon.service"
      "shutdown.target"
    ];
    wantedBy = [
      "sysinit.target"
      "nix-daemon.socket"
      "nix-daemon.service"
    ];
    conflicts = [ "shutdown.target" ];
    path = [
      config.nix.package
      pkgs.coreutils
      pkgs.util-linux
    ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      install -d -m 0755 /persist/nix-var /nix/var/nix
      mountpoint -q /nix/var/nix || mount --bind /persist/nix-var /nix/var/nix
      install -d -m 0755 /nix/var/nix/db /nix/var/nix/profiles /nix/var/nix/gcroots
      if [[ "$(cat /proc/cmdline)" =~ regInfo=([^ ]*) ]]; then
        nix-store --load-db <"''${BASH_REMATCH[1]}"
      fi
      nix-store --verify 2>&1 | tail -n 20 || true
    '';
  };

  nix.settings.build-dir = "/persist/nix-build";
}
