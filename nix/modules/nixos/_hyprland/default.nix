{ pkgs, ... }:
let
  scripts = import ./scripts.nix {
    inherit (pkgs) lib;
    inherit pkgs;
  };
in
{
  imports = [
    ./theme.nix
    ./hyprland.nix
    ./waybar.nix
    ./rofi.nix
    ./swaync.nix
    ./hyprlock.nix
    ./hypridle.nix
    ./wlogout.nix
  ];

  services.displayManager.defaultSession = "hyprland";

  programs.hyprland.enable = true;
  programs.firefox.enable = true;

  hardware.bluetooth.enable = true;
  services.blueman.enable = true;
  services.tumbler.enable = true;
  services.gvfs.enable = true;
  security.polkit.enable = true;

  systemd.user.services.hyprpolkitagent = {
    description = "Hyprpolkitagent - Polkit authentication agent";
    wantedBy = [ "graphical-session.target" ];
    wants = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      Type = "simple";
      ExecStart = "${pkgs.hyprpolkitagent}/libexec/hyprpolkitagent";
      Restart = "on-failure";
      RestartSec = 1;
      TimeoutStopSec = 10;
    };
  };

  environment.systemPackages =
    (with pkgs; [
      ghostty
      ghostty.terminfo
      hyprshutdown
      hyprsunset
      hyprpicker
      pavucontrol
      swappy
      grimblast
      slurp
      wf-recorder
      cliphist
      wl-clipboard
      brightnessctl
      playerctl
      pamixer
      mpv
      btop
      fastfetch
      yazi
      thunar
      nwg-look
      networkmanagerapplet
      libnotify
      yad
    ])
    ++ scripts.all;

  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    xdgOpenUsePortal = true;
    config.hyprland = {
      default = [
        "hyprland"
        "gtk"
      ];
      "org.freedesktop.impl.portal.OpenURI" = "gtk";
      "org.freedesktop.impl.portal.FileChooser" = "gtk";
      "org.freedesktop.impl.portal.Print" = "gtk";
    };
  };
}
