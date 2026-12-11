{ lib, pkgs, ... }:
let
  scripts = import ./scripts.nix { inherit lib pkgs; };
  term = lib.getExe pkgs.ghostty;
in
{
  home-manager.sharedModules = [
    {
      programs.waybar = {
        enable = true;
        settings.mainBar = {
          layer = "top";
          position = "top";
          mode = "dock";
          height = 28;
          spacing = 0;
          exclusive = true;
          passthrough = false;
          gtk-layer-shell = true;
          ipc = true;
          fixed-center = true;
          margin-top = 0;
          margin-left = 0;
          margin-right = 0;
          margin-bottom = 0;

          modules-left = [
            "hyprland/workspaces"
          ];
          modules-center = [
            "clock"
          ];
          modules-right = [
            "cpu"
            "memory"
            "temperature"
            "disk"
            "backlight"
            "network"
            "custom/tailscale"
            "pulseaudio"
            "battery"
            "tray"
            "custom/notification"
          ];

          "hyprland/workspaces" = {
            all-outputs = true;
            active-only = false;
            on-click = "activate";
            format = "{id}";
            persistent-workspaces."*" = [
              1
              2
              3
              4
              5
            ];
          };

          "clock" = {
            format = "{:%a %d %b %H:%M}";
            format-alt = "{:%H:%M:%S}";
            tooltip-format = "<tt>{calendar}</tt>";
            interval = 1;
            calendar = {
              mode = "month";
              mode-mon-col = 3;
              on-scroll = 1;
              format = {
                months = "<span color='#cba6f7'><b>{}</b></span>";
                weekdays = "<span color='#f9e2af'><b>{}</b></span>";
                today = "<span color='#f38ba8'><b>{}</b></span>";
              };
            };
          };

          "cpu" = {
            interval = 2;
            format = " {usage}%";
            tooltip-format = "CPU: {usage}% ({avg_frequency} GHz)";
            on-click = "${term} -e btop";
          };

          "memory" = {
            interval = 3;
            format = " {percentage}%";
            tooltip-format = "RAM: {used:0.1f}G / {total:0.1f}G ({percentage}%)\nSwap: {swapUsed:0.1f}G / {swapTotal:0.1f}G";
            on-click = "${term} -e btop";
          };

          "temperature" = {
            interval = 3;
            thermal-zone = 0;
            critical-threshold = 80;
            format = "{icon} {temperatureC}°C";
            format-critical = " {temperatureC}°C";
            format-icons = [
              ""
              ""
              ""
              ""
            ];
            tooltip-format = "CPU Temp: {temperatureC}°C";
            on-click = "${term} -e btop";
          };

          "disk" = {
            interval = 30;
            path = "/";
            format = "󰋊 {percentage_used}%";
            tooltip-format = "{used} / {total} used ({free} free)";
          };

          "backlight" = {
            format = "{icon} {percent}%";
            format-icons = [
              ""
              ""
              ""
              ""
              ""
              ""
              ""
              ""
              ""
            ];
            tooltip-format = "Brightness: {percent}%";
            scroll-step = 5;
          };

          "custom/tailscale" = {
            exec = "${scripts.waybar-tailscale}/bin/waybar-tailscale";
            return-type = "json";
            format = "{}";
            interval = 10;
            on-click-right = "${scripts.waybar-tailscale}/bin/waybar-tailscale --copy";
          };

          "pulseaudio" = {
            format = "{icon} {volume}%";
            format-muted = "󰝟";
            on-click = "${pkgs.pavucontrol}/bin/pavucontrol -t 3";
            on-click-right = "${pkgs.pamixer}/bin/pamixer -t";
            tooltip-format = "{desc} // {volume}%";
            reverse-scrolling = true;
            scroll-step = 4;
            format-icons = {
              default = [
                ""
                ""
                " "
              ];
              headphone = "󰋋";
              headset = "";
            };
          };

          "network" = {
            interval = 3;
            format-ethernet = "";
            format-wifi = "{icon} {signalStrength}%";
            format-linked = "";
            format-disconnected = "󰌙";
            format-icons = [
              "󰤟"
              "󰤢"
              "󰤥"
              "󰤨"
            ];
            tooltip-format-wifi = "{essid} ({signalStrength}%)\n{ipaddr}\n↓ {bandwidthDownBytes}  ↑ {bandwidthUpBytes}";
            tooltip-format-ethernet = "{ifname}: {ipaddr}\n↓ {bandwidthDownBytes}  ↑ {bandwidthUpBytes}";
            tooltip-format-disconnected = "Disconnected";
            on-click = "${term} -e nmtui-connect";
            on-click-right = "rfkill toggle wlan";
          };

          "battery" = {
            interval = 15;
            states = {
              warning = 25;
              critical = 15;
            };
            format = "{icon} {capacity}%";
            format-charging = " {capacity}%";
            format-plugged = " {capacity}%";
            format-alt = "{icon} {time}";
            format-icons = [
              ""
              ""
              ""
              ""
              ""
            ];
          };

          "tray" = {
            icon-size = 13;
            spacing = 6;
          };

          "custom/notification" = {
            tooltip = false;
            format = "{icon}";
            format-icons = {
              notification = "<span foreground='#f38ba8'><sup></sup></span>";
              none = "";
              dnd-notification = "<span foreground='#f38ba8'><sup></sup></span>";
              dnd-none = "";
            };
            return-type = "json";
            exec-if = "which swaync-client";
            exec = "swaync-client -swb";
            on-click = "swaync-client -t -sw";
            on-click-right = "swaync-client -d -sw";
            escape = true;
          };
        };

        style = ''
          * {
            font-family: "JetBrainsMono Nerd Font", "monospace";
            font-size: 12px;
            font-weight: bold;
            min-height: 0;
            margin: 0px;
            padding: 0px;
            border-radius: 0px;
          }

          @define-color base     #1e1e2e;
          @define-color text     #cdd6f4;
          @define-color subtext0 #a6adc8;
          @define-color surface0 #313244;
          @define-color surface1 #45475a;
          @define-color blue     #89b4fa;
          @define-color lavender #b4befe;
          @define-color peach    #fab387;
          @define-color red      #f38ba8;
          @define-color mauve    #cba6f7;
          @define-color green    #a6e3a1;

          window#waybar {
            background: @base;
            color: @text;
            border-bottom: 1px solid @surface1;
          }

          tooltip {
            background: @base;
            border: 1px solid @blue;
          }

          tooltip label {
            color: @text;
            margin: 0px 6px;
          }

          button {
            box-shadow: none;
            border: none;
            border-radius: 0px;
            padding: 0px 5px 2px 5px;
            margin: 0px;
          }

          #workspaces button {
            background-color: transparent;
            color: @subtext0;
            border-bottom: 2px solid transparent;
          }

          #workspaces button:hover {
            color: @text;
            background: @surface0;
            border-bottom: 2px solid @text;
          }

          #workspaces button.active {
            color: @base;
            background-color: @text;
            border-bottom: 2px solid @text;
          }

          #workspaces button.urgent {
            color: @red;
            border-bottom: 2px solid @red;
          }

          #clock,
          #cpu,
          #memory,
          #temperature,
          #disk,
          #backlight,
          #network,
          #custom-tailscale,
          #pulseaudio,
          #battery,
          #tray,
          #custom-notification {
            margin: 0px 2px;
            padding: 0px 5px 2px 5px;
          }

          #clock { color: @text; }
          #cpu { color: @blue; border-bottom: 2px solid @blue; }
          #memory { color: @lavender; border-bottom: 2px solid @lavender; }
          #temperature { color: @peach; border-bottom: 2px solid @peach; }
          #temperature.critical { color: @red; border-bottom: 2px solid @red; }
          #disk { color: @subtext0; border-bottom: 2px solid @surface1; }
          #backlight { color: @peach; border-bottom: 2px solid @peach; }
          #custom-tailscale.enabled { color: @green; border-bottom: 2px solid @green; }
          #custom-tailscale.disabled { color: @red; border-bottom: 2px solid @red; }
          #pulseaudio { color: @lavender; border-bottom: 2px solid @lavender; }
          #pulseaudio.muted { color: @red; border-bottom: 2px solid @red; }
          #network { color: @mauve; border-bottom: 2px solid @mauve; }
          #battery { color: @green; border-bottom: 2px solid @green; }
          #custom-notification { color: @mauve; }

          @keyframes warn {
            to {
              color: @red;
              border-bottom: 2px solid @red;
            }
          }

          #battery.warning:not(.charging) {
            color: @peach;
            border-bottom: 2px solid @peach;
            animation: warn 1.5s linear infinite alternate;
          }

          #battery.critical:not(.charging) {
            color: @red;
            border-bottom: 2px solid @red;
            animation: warn 0.75s linear infinite alternate;
          }
        '';
      };
    }
  ];
}
