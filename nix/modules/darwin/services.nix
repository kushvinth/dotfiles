{
  flake.modules.darwin.services =
    {
      config,
      lib,
      pkgs,
      user,
      ...
    }:
    let
      brewPrefix = "/opt/homebrew/bin";
      logs = "/Users/${user}/Library/Logs";
      cfgToggle = config.services.sketchybar-toggle;
    in
    {
      options.services.sketchybar-toggle = {
        enable = lib.mkEnableOption "sketchybar-toggle, coordinating SketchyBar with the native menu bar";

        triggerZone = lib.mkOption {
          type = lib.types.int;
          default = 10;
          description = "Distance from the top of the screen (px) that triggers SketchyBar to hide.";
        };

        untriggerZone = lib.mkOption {
          type = lib.types.int;
          default = 30;
          description = "Distance from the top (px) a click must clear to restore SketchyBar (pk/fix-untrigger).";
        };

        menuBarHeight = lib.mkOption {
          type = lib.types.int;
          default = 50;
          description = "Distance from the top (px) defining the menu bar zone.";
        };

        debounce = lib.mkOption {
          type = lib.types.int;
          default = 150;
          description = "Delay in milliseconds before SketchyBar reappears.";
        };
      };

      config = {
        services.sketchybar-toggle.enable = lib.mkDefault true;

        launchd.user.agents = {
          apple-music-discord-rpc = {
            command = "/opt/homebrew/opt/apple-music-discord-rpc/bin/music-rpc";
            serviceConfig = {
              KeepAlive = true;
              RunAtLoad = true;
              WorkingDirectory = "/opt/homebrew/var/apple-music-discord-rpc";
              EnvironmentVariables = {
                PATH = "${brewPrefix}:/opt/homebrew/sbin:/usr/bin:/bin:/usr/sbin:/sbin";
              };
              StandardOutPath = "${logs}/apple-music-discord-rpc.log";
              StandardErrorPath = "${logs}/apple-music-discord-rpc.err";
            };
          };

          rift = {
            command = "${brewPrefix}/rift";
            serviceConfig = {
              KeepAlive = true;
              RunAtLoad = true;
              ProcessType = "Interactive";
              EnvironmentVariables = {
                PATH = "${brewPrefix}:/usr/local/bin:/usr/bin:/bin";
              };
              StandardOutPath = "${logs}/rift.log";
              StandardErrorPath = "${logs}/rift.err";
            };
          };

          sketchybar = {
            command = "${brewPrefix}/sketchybar";
            serviceConfig = {
              KeepAlive = true;
              RunAtLoad = true;
              ProcessType = "Interactive";
              EnvironmentVariables = {
                PATH = "${brewPrefix}:/usr/local/bin:/usr/bin:/bin";
              };
              StandardOutPath = "${logs}/sketchybar.log";
              StandardErrorPath = "${logs}/sketchybar.err";
            };
          };
        }
        // lib.optionalAttrs cfgToggle.enable {
          sketchybar-toggle = {
            serviceConfig = {
              ProgramArguments = [
                "${pkgs.sketchybar-toggle}/bin/sketchybar-toggle"
                "--trigger-zone"
                (toString cfgToggle.triggerZone)
                "--untrigger-zone"
                (toString cfgToggle.untriggerZone)
                "--menu-bar-height"
                (toString cfgToggle.menuBarHeight)
                "--debounce"
                (toString cfgToggle.debounce)
              ];
              RunAtLoad = true;
              KeepAlive = true;
              ProcessType = "Interactive";
              StandardOutPath = "/tmp/sketchybar-toggle.log";
              StandardErrorPath = "/tmp/sketchybar-toggle.log";
            };
          };
        };

        environment.systemPackages = lib.optional cfgToggle.enable pkgs.sketchybar-toggle;
      };
    };
}
