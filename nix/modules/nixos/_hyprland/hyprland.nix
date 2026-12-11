{ lib, pkgs, ... }:
let
  scripts = import ./scripts.nix { inherit lib pkgs; };
  term = lib.getExe pkgs.ghostty;

  monitorsLua = ''
    hl.monitor({
      output = "",
      mode = "preferred",
      position = "auto",
      scale = 1,
    })
  '';

  variablesLua = ''
    mainMod = "SUPER"
    term = "${term}"
    browser = "firefox"
    bar = "${lib.getExe pkgs.waybar}"

    wallpaper = "${lib.getExe scripts.wallpaper}"
    launcher = "${lib.getExe scripts.launcher}"
    clipmanager = "${lib.getExe scripts.clipmanager}"
    screenshot = "${lib.getExe scripts.screenshot}"
    screen_record = "${lib.getExe scripts.screen-record}"
    gamemode = "${lib.getExe scripts.gamemode}"
    keyboardswitch = "${lib.getExe scripts.keyboardswitch}"
    keybinds_yad = "${lib.getExe scripts.keybinds-yad}"
    rofimusic = "${lib.getExe scripts.rofimusic}"
    batterynotify = "${lib.getExe scripts.batterynotify}"
    zoom = "${lib.getExe scripts.zoom}"
  '';

  settingsLua = ''
    hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
    hl.env("XDG_SESSION_DESKTOP", "Hyprland")
    hl.env("XDG_SESSION_TYPE", "wayland")
    hl.env("GDK_BACKEND", "wayland,x11,*")
    hl.env("NIXOS_OZONE_WL", "1")
    hl.env("ELECTRON_OZONE_PLATFORM_HINT", "wayland")
    hl.env("MOZ_ENABLE_WAYLAND", "1")
    hl.env("OZONE_PLATFORM", "wayland")
    hl.env("EGL_PLATFORM", "wayland")
    hl.env("CLUTTER_BACKEND", "wayland")
    hl.env("SDL_VIDEODRIVER", "wayland")
    hl.env("QT_QPA_PLATFORM", "wayland;xcb")
    hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
    hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")
    hl.env("QT_ENABLE_HIGHDPI_SCALING", "1")
    hl.env("WLR_RENDERER_ALLOW_SOFTWARE", "1")
    hl.env("XCURSOR_THEME", "Bibata-Modern-Classic")
    hl.env("XCURSOR_SIZE", "24")

    hl.on("hyprland.start", function()
      hl.exec_cmd(wallpaper)
      hl.exec_cmd(bar)
      hl.exec_cmd("hypridle")
      hl.exec_cmd("swaync")
      hl.exec_cmd("nm-applet --indicator")
      hl.exec_cmd("wl-paste --type text --watch cliphist store")
      hl.exec_cmd("wl-paste --type image --watch cliphist store")
      hl.exec_cmd(batterynotify)
    end)

    hl.config({
      input = {
        kb_layout = "us",
        repeat_delay = 275,
        repeat_rate = 35,
        numlock_by_default = true,
        follow_mouse = 0, -- Match Rift focus_follows_mouse = false
        touchpad = {
          natural_scroll = false,
        },
        sensitivity = 0,
        force_no_accel = true,
      },
      general = {
        gaps_in = 6,
        gaps_out = 8,
        border_size = 1, -- Crisp rectangular border
        col = {
          active_border = {
            colors = { "rgba(ca9ee6ff)", "rgba(f2d5cfff)" },
            angle = 45,
          },
          inactive_border = {
            colors = { "rgba(45475acc)", "rgba(313244cc)" },
            angle = 45,
          },
        },
        resize_on_border = true,
        layout = "dwindle",
      },
      decoration = {
        shadow = {
          enabled = false,
        },
        rounding = 0, -- Rectangular window corners (no rounding)
        dim_special = 0.3,
        blur = {
          enabled = true,
          special = true,
          size = 6,
          passes = 2,
          new_optimizations = true,
          ignore_opacity = true,
          xray = false,
        },
      },
      group = {
        col = {
          border_active = {
            colors = { "rgba(ca9ee6ff)", "rgba(f2d5cfff)" },
            angle = 45,
          },
          border_inactive = {
            colors = { "rgba(45475acc)", "rgba(313244cc)" },
            angle = 45,
          },
          border_locked_active = {
            colors = { "rgba(ca9ee6ff)", "rgba(f2d5cfff)" },
            angle = 45,
          },
          border_locked_inactive = {
            colors = { "rgba(45475acc)", "rgba(313244cc)" },
            angle = 45,
          },
        },
      },
      ecosystem = {
        no_update_news = true,
        no_donation_nag = true,
      },
      misc = {
        disable_hyprland_logo = true,
        mouse_move_focuses_monitor = true,
        swallow_regex = "^(com\\.mitchellh\\.ghostty|ghostty)$",
        enable_swallow = true,
      },
      dwindle = {
        preserve_split = true,
      },
      master = {
        new_status = "master",
        new_on_top = true,
        mfact = 0.6,
      },
      binds = {
        workspace_back_and_forth = 0,
      },
    })

    hl.gesture({
      fingers = 3,
      direction = "horizontal",
      action = "workspace",
    })
  '';

  animationsLua = ''
    hl.curve("md3_decel", { type = "bezier", points = { { 0.05, 0.7 }, { 0.1, 1 } } })
    hl.curve("easeOutExpo", { type = "bezier", points = { { 0.16, 1 }, { 0.3, 1 } } })

    hl.animation({ leaf = "windows", enabled = true, speed = 3, bezier = "md3_decel", style = "popin 60%" })
    hl.animation({ leaf = "border", enabled = true, speed = 10, bezier = "default" })
    hl.animation({ leaf = "fade", enabled = true, speed = 2.5, bezier = "md3_decel" })
    hl.animation({ leaf = "workspaces", enabled = true, speed = 3.5, bezier = "easeOutExpo", style = "slide" })
    hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 3, bezier = "md3_decel", style = "slidefade" })
  '';

  bindsLua = ''
    -- === Rift Window Manager Core Binds (ALT = primary, ALT+SHIFT = hyper) ===

    -- Focus (vim motions + arrows)
    hl.bind("ALT + H", hl.dsp.focus({ direction = "l" }))
    hl.bind("ALT + J", hl.dsp.focus({ direction = "d" }))
    hl.bind("ALT + K", hl.dsp.focus({ direction = "u" }))
    hl.bind("ALT + L", hl.dsp.focus({ direction = "r" }))
    hl.bind("ALT + left", hl.dsp.focus({ direction = "l" }))
    hl.bind("ALT + down", hl.dsp.focus({ direction = "d" }))
    hl.bind("ALT + up", hl.dsp.focus({ direction = "u" }))
    hl.bind("ALT + right", hl.dsp.focus({ direction = "r" }))

    -- Focus prev / next / recent
    hl.bind("ALT + Tab", hl.dsp.window.cycle_next({ prev = true }))
    hl.bind("ALT + N", hl.dsp.window.cycle_next())
    hl.bind("ALT + P", hl.dsp.window.cycle_next({ prev = true }))

    -- Move / swap windows (ALT + SHIFT + HJKL / arrows)
    hl.bind("ALT + SHIFT + H", hl.dsp.window.move({ direction = "l" }))
    hl.bind("ALT + SHIFT + J", hl.dsp.window.move({ direction = "d" }))
    hl.bind("ALT + SHIFT + K", hl.dsp.window.move({ direction = "u" }))
    hl.bind("ALT + SHIFT + L", hl.dsp.window.move({ direction = "r" }))
    hl.bind("ALT + SHIFT + left", hl.dsp.window.move({ direction = "l" }))
    hl.bind("ALT + SHIFT + down", hl.dsp.window.move({ direction = "d" }))
    hl.bind("ALT + SHIFT + up", hl.dsp.window.move({ direction = "u" }))
    hl.bind("ALT + SHIFT + right", hl.dsp.window.move({ direction = "r" }))

    -- Workspaces 1..10 (Rift ALT + 1..0 / ALT+SHIFT + 1..0 + SUPER extras)
    for i = 1, 10 do
      local key = i % 10
      hl.bind("ALT + " .. key, hl.dsp.focus({ workspace = i }))
      hl.bind("ALT + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
      hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }))
      hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
      hl.bind(mainMod .. " + CTRL + " .. key, hl.dsp.window.move({ workspace = i, follow = false }))
    end

    -- Adjacent & previous workspaces
    hl.bind("ALT + SHIFT + B", hl.dsp.focus({ workspace = "r-1" }))
    hl.bind("ALT + SHIFT + N", hl.dsp.focus({ workspace = "r+1" }))
    hl.bind("ALT + grave", hl.dsp.focus({ workspace = "previous" }))

    -- Window actions (Rift hyper + P / Return / M / F)
    hl.bind("ALT + SHIFT + P", hl.dsp.window.float({ action = "toggle" }))
    hl.bind("ALT + SHIFT + Return", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
    hl.bind("ALT + SHIFT + M", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
    hl.bind("ALT + SHIFT + F", hl.dsp.window.fullscreen({ mode = "maximized" }))

    -- Layout & grouping (Rift ALT + G/O/T/B/W/Return/=/−)
    hl.bind("ALT + G", hl.dsp.group.toggle())
    hl.bind("ALT + bracketleft", hl.dsp.group.active({ index = -1 }))
    hl.bind("ALT + bracketright", hl.dsp.group.active({ index = 1 }))
    hl.bind("ALT + O", hl.dsp.layout("togglesplit"))
    hl.bind("ALT + T", function() hl.config({ general = { layout = "dwindle" } }) end)
    hl.bind("ALT + B", function() hl.config({ general = { layout = "dwindle" } }) end)
    hl.bind("ALT + W", function() hl.config({ general = { layout = "master" } }) end)
    hl.bind("ALT + Return", hl.dsp.layout("swapwithmaster"))
    hl.bind("ALT + equal", hl.dsp.layout("addmaster"))
    hl.bind("ALT + minus", hl.dsp.layout("removemaster"))

    -- Overview / Launcher / Reload (Rift + Spotlight/Raycast muscle memory)
    hl.bind("ALT + space", hl.dsp.exec_cmd(launcher .. " drun"))
    hl.bind("ALT + SHIFT + space", hl.dsp.exec_cmd(launcher .. " window"))
    hl.bind("ALT + M", hl.dsp.exec_cmd(launcher .. " window"))
    hl.bind("ALT + SHIFT + R", hl.dsp.exec_cmd("hyprctl reload"))

    -- Resize modal mode (Rift ALT + R)
    hl.define_submap("resize", function()
      hl.bind("H", hl.dsp.window.resize({ x = -30, y = 0 }), { repeating = true })
      hl.bind("L", hl.dsp.window.resize({ x = 30, y = 0 }), { repeating = true })
      hl.bind("K", hl.dsp.window.resize({ x = 0, y = -30 }), { repeating = true })
      hl.bind("J", hl.dsp.window.resize({ x = 0, y = 30 }), { repeating = true })
      hl.bind("left", hl.dsp.window.resize({ x = -30, y = 0 }), { repeating = true })
      hl.bind("right", hl.dsp.window.resize({ x = 30, y = 0 }), { repeating = true })
      hl.bind("up", hl.dsp.window.resize({ x = 0, y = -30 }), { repeating = true })
      hl.bind("down", hl.dsp.window.resize({ x = 0, y = 30 }), { repeating = true })
      hl.bind("Escape", hl.dsp.submap("reset"))
      hl.bind("Return", hl.dsp.submap("reset"))
    end)
    hl.bind("ALT + R", hl.dsp.submap("resize"))

    -- === Desktop / SUPER Extras (Sly-Harvey Rice + Ghostty) ===

    -- Instant resize (SUPER + SHIFT + HJKL / Arrows)
    hl.bind(mainMod .. " + SHIFT + right", hl.dsp.window.resize({ x = 30, y = 0 }), { repeating = true })
    hl.bind(mainMod .. " + SHIFT + left", hl.dsp.window.resize({ x = -30, y = 0 }), { repeating = true })
    hl.bind(mainMod .. " + SHIFT + up", hl.dsp.window.resize({ x = 0, y = -30 }), { repeating = true })
    hl.bind(mainMod .. " + SHIFT + down", hl.dsp.window.resize({ x = 0, y = 30 }), { repeating = true })
    hl.bind(mainMod .. " + SHIFT + L", hl.dsp.window.resize({ x = 30, y = 0 }), { repeating = true })
    hl.bind(mainMod .. " + SHIFT + H", hl.dsp.window.resize({ x = -30, y = 0 }), { repeating = true })
    hl.bind(mainMod .. " + SHIFT + K", hl.dsp.window.resize({ x = 0, y = -30 }), { repeating = true })
    hl.bind(mainMod .. " + SHIFT + J", hl.dsp.window.resize({ x = 0, y = 30 }), { repeating = true })

    -- Applications (Ghostty!)
    hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(term))
    hl.bind(mainMod .. " + T", hl.dsp.exec_cmd(term))
    hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(term .. " --class=fileManager -e yazi"))
    hl.bind(mainMod .. " + SHIFT + E", hl.dsp.exec_cmd("thunar"))
    hl.bind(mainMod .. " + C", hl.dsp.exec_cmd(term .. " -e nvim"))
    hl.bind(mainMod .. " + F", hl.dsp.exec_cmd(browser))
    hl.bind("CONTROL + ALT + delete", hl.dsp.exec_cmd(term .. " -e btop"))
    hl.bind("CONTROL + ALT + M", hl.dsp.exec_cmd(term .. " --class=fetch --wait-after-command=true -e fastfetch"))

    -- Launchers & pickers
    hl.bind(mainMod .. " + A", hl.dsp.exec_cmd(launcher .. " drun"))
    hl.bind(mainMod .. " + space", hl.dsp.exec_cmd(launcher .. " drun"))
    hl.bind(mainMod .. " + Tab", hl.dsp.exec_cmd(launcher .. " window"))
    hl.bind(mainMod .. " + SHIFT + W", hl.dsp.exec_cmd(launcher .. " wallpaper"))
    hl.bind(mainMod .. " + Z", hl.dsp.exec_cmd(launcher .. " emoji"))
    hl.bind(mainMod .. " + SHIFT + T", hl.dsp.exec_cmd(launcher .. " tmux"))
    hl.bind(mainMod .. " + M", hl.dsp.exec_cmd(rofimusic))
    hl.bind(mainMod .. " + V", hl.dsp.exec_cmd(clipmanager))
    hl.bind(mainMod .. " + slash", hl.dsp.exec_cmd(keybinds_yad))
    hl.bind(mainMod .. " + question", hl.dsp.exec_cmd(keybinds_yad))
    hl.bind("ALT + question", hl.dsp.exec_cmd(keybinds_yad))

    -- Window & session actions
    hl.bind(mainMod .. " + Q", hl.dsp.window.close())
    hl.bind("ALT + SHIFT + Q", hl.dsp.window.close())
    hl.bind("ALT + F4", hl.dsp.window.kill())
    hl.bind(mainMod .. " + delete", hl.dsp.exec_cmd("hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"))
    hl.bind(mainMod .. " + W", hl.dsp.window.float({ action = "toggle" }))
    hl.bind(mainMod .. " + S", hl.dsp.workspace.toggle_special("special"))
    hl.bind(mainMod .. " + CTRL + S", hl.dsp.window.move({ workspace = "special", follow = false }))
    hl.bind(mainMod .. " + ALT + L", hl.dsp.exec_cmd("hyprlock"))
    hl.bind(mainMod .. " + backspace", hl.dsp.exec_cmd("pkill -x wlogout || wlogout -b 4"))
    hl.bind("CONTROL + escape", hl.dsp.exec_cmd("pkill -x waybar || " .. bar))

    -- Notifications, audio, color picker, zoom, night mode, gamemode
    hl.bind(mainMod .. " + SHIFT + N", hl.dsp.exec_cmd("swaync-client -t -sw"))
    hl.bind(mainMod .. " + SHIFT + A", hl.dsp.exec_cmd("pavucontrol"))
    hl.bind(mainMod .. " + CTRL + C", hl.dsp.exec_cmd("hyprpicker --autocopy --format=hex"))
    hl.bind(mainMod .. " + F9", hl.dsp.exec_cmd("hyprsunset --temperature 2500"))
    hl.bind(mainMod .. " + F10", hl.dsp.exec_cmd("pkill hyprsunset"))
    hl.bind(mainMod .. " + ALT + G", hl.dsp.exec_cmd(gamemode))
    hl.bind(mainMod .. " + ALT + K", hl.dsp.exec_cmd(keyboardswitch))
    hl.bind(mainMod .. " + CTRL + mouse_down", hl.dsp.exec_cmd(zoom .. " in"))
    hl.bind(mainMod .. " + CTRL + mouse_up", hl.dsp.exec_cmd(zoom .. " out"))

    -- Screenshots & screen recording
    hl.bind(mainMod .. " + P", hl.dsp.exec_cmd(screenshot .. " s"))
    hl.bind(mainMod .. " + CTRL + P", hl.dsp.exec_cmd(screenshot .. " sf"))
    hl.bind(mainMod .. " + print", hl.dsp.exec_cmd(screenshot .. " m"))
    hl.bind(mainMod .. " + ALT + P", hl.dsp.exec_cmd(screenshot .. " p"))
    hl.bind(mainMod .. " + SHIFT + R", hl.dsp.exec_cmd(screen_record .. " a"))
    hl.bind(mainMod .. " + CTRL + R", hl.dsp.exec_cmd(screen_record .. " m"))

    -- Workspace navigation & scroll
    hl.bind(mainMod .. " + CTRL + right", hl.dsp.focus({ workspace = "r+1" }))
    hl.bind(mainMod .. " + CTRL + left", hl.dsp.focus({ workspace = "r-1" }))
    hl.bind(mainMod .. " + CTRL + down", hl.dsp.focus({ workspace = "empty" }))
    hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
    hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))
    hl.bind("ALT + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
    hl.bind("ALT + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

    -- Mouse drag / resize
    hl.bind("ALT + mouse:272", hl.dsp.window.drag(), { mouse = true })
    hl.bind("ALT + mouse:273", hl.dsp.window.resize(), { mouse = true })
    hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
    hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

    -- Hardware keys
    hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl set 2%-"), { repeating = true, locked = true })
    hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl set +2%"), { repeating = true, locked = true })
    hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("pamixer -d 2"), { repeating = true, locked = true })
    hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("pamixer -i 2"), { repeating = true, locked = true })
    hl.bind("XF86AudioMute", hl.dsp.exec_cmd("pamixer -t"), { locked = true })
    hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("pamixer --default-source -t"), { locked = true })
    hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
    hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
    hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
    hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })
  '';

  rulesLua = ''
    -- Layer blur
    hl.layer_rule({
      match = { namespace = "^(rofi)$" },
      blur = true,
      ignore_alpha = 0.7,
    })
    hl.layer_rule({
      match = { namespace = "^(swaync-control-center)$" },
      blur = true,
      ignore_alpha = 0.7,
    })
    hl.layer_rule({
      match = { namespace = "^(swaync-notification-window)$" },
      blur = true,
      ignore_alpha = 0.8,
    })
    hl.layer_rule({
      match = { namespace = "^(waybar)$" },
      blur = true,
      ignore_alpha = 0.7,
    })

    -- Browsers opaque
    hl.window_rule({
      match = { class = "^([Ff]irefox|[Zz]en(-beta|-browser)?|[Ff]loorp|[Bb]rave-browser.*)$" },
      opacity = "1.00 1.00",
    })

    -- Terminals & Ghostty
    hl.window_rule({
      match = { class = "^(com\\.mitchellh\\.ghostty|ghostty)$" },
      opacity = "0.96 0.88",
    })
    hl.window_rule({
      match = { class = "^(fileManager)$" },
      opacity = "0.85 0.75",
    })

    -- Translucent desktop apps
    hl.window_rule({
      match = { class = "^(obsidian|gcr-prompter|[Dd]iscord|[Vv]esktop)$" },
      opacity = "0.90 0.80",
    })
    hl.window_rule({
      match = { class = "^(org\\.gnome\\.Nautilus|[Tt]hunar|code|code-url-handler|VSCodium)$" },
      opacity = "0.85 0.75",
    })

    -- Floating tools & dialogs (matching Rift rules + Sly-Harvey)
    hl.window_rule({
      match = {
        class = "^(yad|nwg-look|pavucontrol|org\\.pulseaudio\\.pavucontrol|blueman-manager|\\.blueman-manager-wrapped|nm-applet|nm-connection-editor|file-roller|org\\.gnome\\.FileRoller|xdg-desktop-portal-gtk|vlc|qalculate-gtk|gnome-calculator)$",
      },
      float = true,
      opacity = "0.90 0.80",
    })
    hl.window_rule({
      match = { class = "^(fetch)$" },
      opacity = "0.85 0.75",
      float = true,
      center = true,
      size = "980 420",
    })
    hl.window_rule({
      match = {
        title = "^(Picture-in-Picture)$",
        class = "^([Zz]en(-beta|-browser)?|[Ff]loorp|[Ff]irefox)$",
      },
      float = true,
      pin = true,
    })
  '';
in
{
  home-manager.sharedModules = [
    {
      services.awww.enable = true;

      xdg.configFile."hypr/icons" = {
        source = ./assets/icons;
        recursive = true;
      };

      wayland.windowManager.hyprland = {
        enable = true;
        configType = "lua";
        # Provided system-wide by programs.hyprland in default.nix.
        package = null;
        portalPackage = null;
        xwayland.enable = true;

        # Ordered entrypoint so variables.lua always loads before settings/binds.
        extraLuaFiles = {
          "00-init.lua" = {
            autoLoad = true;
            content = ''
              require("monitors")
              require("variables")
              require("settings")
              require("animations")
              require("binds")
              require("rules")
            '';
          };
          "monitors.lua" = {
            autoLoad = false;
            content = monitorsLua;
          };
          "variables.lua" = {
            autoLoad = false;
            content = variablesLua;
          };
          "settings.lua" = {
            autoLoad = false;
            content = settingsLua;
          };
          "animations.lua" = {
            autoLoad = false;
            content = animationsLua;
          };
          "binds.lua" = {
            autoLoad = false;
            content = bindsLua;
          };
          "rules.lua" = {
            autoLoad = false;
            content = rulesLua;
          };
        };
      };
    }
  ];
}
