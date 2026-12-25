{ lib, pkgs, ... }:
{
  home-manager.sharedModules = [
    {
      programs.rofi = {
        enable = true;
        package = pkgs.rofi;
        plugins = [ pkgs.rofi-emoji ];
        settings = {
          modi = "drun,run,filebrowser,window";
          terminal = lib.getExe pkgs.ghostty;
          case-sensitive = false;
          cycle = true;
          show-icons = true;
          matching = "normal";
          tokenize = true;
          drun-display-format = "{name} [<span weight='light' size='small'><i>({generic})</i></span>]";
          run-shell-command = "{terminal} -e {cmd}";
          display-window = "Windows";
          display-run = "Run";
          display-ssh = "SSH";
          display-drun = "Apps";
          display-filebrowser = "Files";
        };
      };

      xdg.configFile = {
        "rofi/launchers" = {
          source = ./assets/rofi/launchers;
          recursive = true;
        };
        "rofi/colors" = {
          source = ./assets/rofi/colors;
          recursive = true;
        };
        "rofi/fonts.rasi".source = ./assets/rofi/fonts.rasi;
      };
    }
  ];
}
