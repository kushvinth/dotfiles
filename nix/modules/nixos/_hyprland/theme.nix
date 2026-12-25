{ pkgs, ... }:
let
  variant = "mocha";
  accent = "mauve";
  catppuccin = "catppuccin-${variant}-${accent}";
  catppuccin-kvantum-pkg = pkgs.catppuccin-kvantum.override { inherit variant accent; };
  catppuccin-gtk-pkg = pkgs.catppuccin-gtk.override {
    inherit variant;
    accents = [ accent ];
    size = "compact";
  };
in
{
  fonts = {
    fontDir.enable = true;
    packages = with pkgs; [
      nerd-fonts.jetbrains-mono
      noto-fonts
      noto-fonts-color-emoji
    ];
    fontconfig = {
      enable = true;
      antialias = true;
      defaultFonts = {
        monospace = [
          "JetBrainsMono Nerd Font"
          "Noto Mono"
        ];
        sansSerif = [ "Noto Sans" ];
        serif = [ "Noto Serif" ];
        emoji = [ "Noto Color Emoji" ];
      };
      # Sly-Harvey rofi .rasi themes reference "JetBrains Mono Nerd Font" with a space.
      localConf = ''
        <?xml version="1.0"?>
        <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
        <fontconfig>
          <alias>
            <family>JetBrains Mono Nerd Font</family>
            <prefer><family>JetBrainsMono Nerd Font</family></prefer>
          </alias>
        </fontconfig>
      '';
    };
  };

  home-manager.sharedModules = [
    (
      { config, ... }:
      {
        home.packages = [ catppuccin-kvantum-pkg ];

        qt = {
          enable = true;
          platformTheme.name = "gtk3";
          style.name = "kvantum";
        };

        gtk = {
          enable = true;
          gtk2.force = true;
          theme = {
            name = "${catppuccin}-compact";
            package = catppuccin-gtk-pkg;
          };
          iconTheme = {
            package = pkgs.papirus-icon-theme;
            name = "Papirus-Dark";
          };
          gtk3.extraConfig."gtk-application-prefer-dark-theme" = "1";
          gtk4 = {
            theme = config.gtk.theme;
            extraConfig."gtk-application-prefer-dark-theme" = "1";
          };
        };

        home.sessionVariables.ADW_COLOR_SCHEME = "prefer-dark";

        dconf.settings."org/gnome/desktop/interface".color-scheme = "prefer-dark";

        home.pointerCursor = {
          enable = true;
          gtk.enable = true;
          x11.enable = true;
          package = pkgs.bibata-cursors;
          name = "Bibata-Modern-Classic";
          size = 24;
        };

        xdg.configFile = {
          "gtk-4.0/assets" = {
            force = true;
            source = "${config.gtk.theme.package}/share/themes/${config.gtk.theme.name}/gtk-4.0/assets";
          };
          "gtk-4.0/gtk.css" = {
            force = true;
            source = "${config.gtk.theme.package}/share/themes/${config.gtk.theme.name}/gtk-4.0/gtk.css";
          };
          "gtk-4.0/gtk-dark.css" = {
            force = true;
            source = "${config.gtk.theme.package}/share/themes/${config.gtk.theme.name}/gtk-4.0/gtk-dark.css";
          };
          "Kvantum/${catppuccin}".source = "${catppuccin-kvantum-pkg}/share/Kvantum/${catppuccin}";
          "Kvantum/kvantum.kvconfig".source = (pkgs.formats.ini { }).generate "kvantum.kvconfig" {
            General.theme = catppuccin;
          };
        };
      }
    )
  ];
}
