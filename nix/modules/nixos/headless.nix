{
  flake.modules.nixos.headless = {
    services.displayManager.gdm.enable = false;
    services.desktopManager.gnome.enable = false;
  };
}
