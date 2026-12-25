{
  home-manager.sharedModules = [
    {
      xdg.configFile."wlogout/icons".source = ./assets/wlogout-icons;

      programs.wlogout = {
        enable = true;
        layout = [
          {
            label = "logout";
            action = "hyprshutdown || hyprctl dispatch exit 0";
            text = "Exit";
            keybind = "e";
          }
          {
            label = "shutdown";
            action = "systemctl poweroff";
            text = "Shutdown";
            keybind = "s";
          }
          {
            label = "suspend";
            action = "systemctl suspend";
            text = "Suspend";
            keybind = "u";
          }
          {
            label = "reboot";
            action = "systemctl reboot";
            text = "Reboot";
            keybind = "r";
          }
        ];
        style = ''
          window {
            font-family: "JetBrainsMono Nerd Font", monospace;
            font-size: 14pt;
            color: #cdd6f4;
            background-color: rgba(30, 30, 46, 0.55);
          }

          button {
            border-radius: 0px;
            background-repeat: no-repeat;
            background-position: center;
            background-size: 25%;
            border: 1px solid #45475a;
            background-color: rgba(30, 30, 46, 0);
            margin: 5px;
            transition: box-shadow 0.2s ease-in-out, background-color 0.2s ease-in-out;
          }

          button:hover {
            background-color: rgba(49, 50, 68, 0.35);
          }

          button:focus {
            background-color: #cba6f7;
            color: #1e1e2e;
          }

          #logout { background-image: image(url("icons/logout.png")); }
          #logout:focus { background-image: image(url("icons/logout-hover.png")); }
          #suspend { background-image: image(url("icons/sleep.png")); }
          #suspend:focus { background-image: image(url("icons/sleep-hover.png")); }
          #shutdown { background-image: image(url("icons/power.png")); }
          #shutdown:focus { background-image: image(url("icons/power-hover.png")); }
          #reboot { background-image: image(url("icons/restart.png")); }
          #reboot:focus { background-image: image(url("icons/restart-hover.png")); }
        '';
      };
    }
  ];
}
