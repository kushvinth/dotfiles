{ config, lib, ... }:
let
  guest = config.flake.nixosConfigurations.dev-guest;
in
{
  perSystem =
    { pkgs, ... }:
    let
      isDarwin = pkgs.stdenv.hostPlatform.isDarwin;
      devSessionSync = pkgs.writers.writePython3Bin "dev-session-sync" {
        doCheck = false;
      } (builtins.readFile ./dev-session-sync.py);
      devctl = pkgs.writeShellApplication {
        name = "devctl";
        runtimeInputs = with pkgs; [
          vfkit
          socat
          openssh
          rsync
          git
          coreutils
          findutils
          gnused
          gawk
          gnugrep
          curl
          devSessionSync
        ];
        text = builtins.readFile ./devctl.sh;
      };
    in
    {
      packages = lib.optionalAttrs isDarwin { inherit devctl; };
      overlayAttrs = lib.optionalAttrs isDarwin { inherit devctl; };
    };

  flake.modules.darwin.devvm = {
    imports = [
      ./_host/builder.nix
      ./_host/pf.nix
      ./_host/zsh.nix
    ];
    _module.args.devGuest = guest;
  };
}
