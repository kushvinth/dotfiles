{ pkgs, ... }:
let
  scripts = import ./scripts.nix {
    inherit (pkgs) lib;
    inherit pkgs;
  };
in
{
  home-manager.sharedModules = [
    {
      services.swaync = {
        enable = true;
        settings = {
          "$schema" = "/etc/xdg/swaync/configSchema.json";
          positionX = "right";
          positionY = "top";
          cssPriority = "user";
          control-center-margin-top = 10;
          control-center-margin-bottom = 10;
          control-center-margin-right = 10;
          control-center-margin-left = 0;
          notification-icon-size = 64;
          notification-body-image-height = 100;
          notification-body-image-width = 200;
          timeout = 6;
          timeout-low = 3;
          timeout-critical = 0;
          fit-to-screen = false;
          control-center-width = 400;
          control-center-height = 720;
          notification-window-width = 375;
          keyboard-shortcuts = true;
          image-visibility = "when-available";
          transition-time = 200;
          hide-on-clear = false;
          hide-on-action = true;
          script-fail-notify = true;
          widgets = [
            "title"
            "dnd"
            "menubar#desktop"
            "volume"
            "mpris"
            "notifications"
            "buttons-grid"
          ];
          widget-config = {
            title = {
              text = " Quick settings";
              clear-all-button = true;
              button-text = "";
            };
            "menubar#desktop" = {
              "menu#screenshot" = {
                label = "󰄀  Screenshot";
                position = "left";
                actions = [
                  {
                    label = "Whole screen";
                    command = "sh -c 'swaync-client -cp; sleep 1; ${scripts.screenshot}/bin/screenshot m'";
                  }
                  {
                    label = "Select region";
                    command = "sh -c 'swaync-client -cp; ${scripts.screenshot}/bin/screenshot s'";
                  }
                ];
              };
              "menu#power" = {
                label = "  Power Menu";
                position = "left";
                actions = [
                  {
                    label = "  Shut down";
                    command = "systemctl poweroff";
                  }
                  {
                    label = "  Reboot";
                    command = "systemctl reboot";
                  }
                  {
                    label = "  Logout";
                    command = "hyprshutdown || hyprctl dispatch exit 0";
                  }
                  {
                    label = "  Lock";
                    command = "hyprlock";
                  }
                ];
              };
            };
            volume = {
              label = "";
              expand-button-label = "";
              collapse-button-label = "";
              show-per-app = true;
              show-per-app-icon = true;
              show-per-app-label = true;
            };
            dnd.text = " Do Not Disturb";
            mpris = {
              image-size = 96;
              image-radius = 0;
            };
            notifications = {
              text = "Notifications";
              clear-all-button = true;
              button-text = " Clear";
            };
            "buttons-grid".actions = [
              {
                label = "󰝟";
                type = "toggle";
                command = "${pkgs.pamixer}/bin/pamixer -t";
                update-command = "sh -c '${pkgs.pamixer}/bin/pamixer --get-mute | grep -q true && echo true || echo false'";
              }
              {
                label = "󰍭";
                type = "toggle";
                command = "${pkgs.pamixer}/bin/pamixer --default-source -t";
                update-command = "sh -c '${pkgs.pamixer}/bin/pamixer --get-mute --default-source | grep -q true && echo true || echo false'";
              }
              {
                label = "";
                type = "toggle";
                command = "blueman-manager";
                update-command = "sh -c 'bluetoothctl show | grep -q \"Powered: yes\" && echo true || echo false'";
              }
              {
                label = "󰤨";
                type = "toggle";
                command = "sh -c '[ \"$SWAYNC_TOGGLE_STATE\" = true ] && nmcli radio wifi on || nmcli radio wifi off'";
                update-command = "sh -c 'nmcli radio wifi | grep -q enabled && echo true || echo false'";
              }
              {
                label = "🎮";
                type = "toggle";
                command = "${scripts.gamemode}/bin/gamemode";
                update-command = "hyprctl getoption animations:enabled | grep -q 'int: 1' && echo false || echo true";
              }
              {
                label = "󰤄";
                type = "toggle";
                command = "sh -c '${pkgs.procps}/bin/pgrep -x hyprsunset >/dev/null && ${pkgs.procps}/bin/pkill hyprsunset || nohup ${pkgs.hyprsunset}/bin/hyprsunset --temperature 3500 >/tmp/hyprsunset.log 2>&1 &'";
                update-command = "sh -c 'pgrep -x hyprsunset >/dev/null && echo true || echo false'";
              }
              {
                label = "☕";
                type = "toggle";
                command = "systemctl --user is-active --quiet hypridle.service && systemctl --user stop hypridle.service || systemctl --user start hypridle.service";
                update-command = "pgrep -x hypridle >/dev/null && echo false || echo true";
              }
            ];
          };
        };
        style = ''
          @define-color base   #1E1D2E;
          @define-color mantle #181825;
          @define-color text   #cdd6f4;
          @define-color subtext0 #a6adc8;
          @define-color subtext1 #bac2de;
          @define-color surface0 #313244;
          @define-color surface1 #45475a;
          @define-color surface2 #585b70;
          @define-color blue   #89b4fa;
          @define-color mauve  #cba6f7;

          * {
            font-family: "JetBrainsMono Nerd Font", monospace;
            border-radius: 0px;
          }

          .notification {
            background: @base;
            border: 1px solid @mauve;
            margin: 6px 0;
          }

          .close-button {
            background: transparent;
            color: transparent;
          }

          .summary { color: @text; font-size: 16px; background: transparent; }
          .time { color: @subtext0; font-size: 14px; background: transparent; margin-right: 18px; }
          .body { background: transparent; font-size: 14px; color: @subtext1; }

          .control-center {
            background: alpha(@base, 0.90);
            border: 1px solid @mauve;
          }

          .notification-row,
          .notification-group {
            outline: none;
            background: transparent;
            border: none;
          }

          .widget-title > label { margin: 18px 10px; font-size: 20px; font-weight: 500; }
          .widget-title > button {
            font-weight: 700;
            padding: 7px 6px;
            margin-right: 10px;
            background: transparent;
            color: @text;
            border: none;
          }
          .widget-title > button:hover { background: @surface0; }

          .widget-menubar > box > box > button {
            background: alpha(@surface0, 0.85);
            min-width: 185px;
            min-height: 46px;
            margin: 4px;
            font-size: 14px;
          }
          .widget-menubar button:hover { background: @mauve; color: @base; }

          .widget-buttons-grid > flowbox > flowboxchild {
            background: @surface0;
            min-height: 40px;
            min-width: 85px;
            margin: 5px;
          }
          .widget-buttons-grid > flowbox > flowboxchild > button { background: transparent; border: none; }
          .widget-buttons-grid > flowbox > flowboxchild > button:hover { background: @mauve; color: @base; }

          .widget-volume > box {
            background: alpha(@surface0, 0.85);
            margin: 5px 10px;
            min-height: 46px;
          }

          .widget-dnd { margin: 6px 10px; padding: 0 12px; font-size: 1.1rem; }
          .widget-dnd > switch { background: @surface0; padding: 2px; }
          .widget-dnd > switch:checked { background: @mauve; }

          .toggle:checked { background: @surface1; }
          .toggle:checked:hover { background: @surface2; }
        '';
      };
    }
  ];
}
