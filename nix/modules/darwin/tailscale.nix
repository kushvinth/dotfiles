{
  flake.modules.darwin.tailscale =
    { pkgs, ... }:
    {
      services.tailscale.enable = true;
      environment.systemPackages = [ pkgs.tailscale ];

      home-manager.sharedModules = [
        {
          programs.zsh.shellAliases.tailscale = "/Applications/Tailscale.app/Contents/MacOS/Tailscale";
        }
      ];
    };
}
