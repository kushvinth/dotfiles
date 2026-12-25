{ lib, pkgs, ... }:
let
  defaultWallpaper = "cyberpunk.png";
  wallpaperDir = ../../../../wallpaper;

  wallpaperThumbs = pkgs.runCommand "wallpaper-thumbnails" { buildInputs = [ pkgs.imagemagick ]; } ''
    mkdir -p $out
    for wallpaper in "${wallpaperDir}"/*; do
      case "$wallpaper" in
        *.jpg|*.jpeg|*.png|*.webp|*.gif|*.jxl) ;;
        *) continue ;;
      esac
      [ -f "$wallpaper" ] || continue
      wallpaper_name=$(basename "$wallpaper")
      wallpaper_name="''${wallpaper_name%.*}"
      thumbnail_size="320x180"
      if [ ! -f "$out/''${wallpaper_name}.jpg" ]; then
        magick "$wallpaper[0]" -strip -gravity center -thumbnail "''${thumbnail_size}^" -extent "$thumbnail_size" "$out/''${wallpaper_name}.jpg"
      fi
    done
  '';

  wallpaper = pkgs.writeShellScriptBin "wallpaper" ''
    export PATH="${
      lib.makeBinPath [
        pkgs.awww
        pkgs.coreutils
        pkgs.gnugrep
        pkgs.procps
      ]
    }:$PATH"

    if ! pgrep -x awww-daemon >/dev/null 2>&1; then
      awww-daemon >/dev/null 2>&1 &
    fi

    # Wait briefly for awww-daemon socket on session start
    for _ in $(seq 1 25); do
      awww query >/dev/null 2>&1 && break
      sleep 0.2
    done

    awww restore >/dev/null 2>&1 || true

    if ! awww query 2>/dev/null | grep -q "image:"; then
      awww img "${wallpaperDir}/${defaultWallpaper}" \
        --transition-step 255 --transition-duration 1 --transition-fps 60 --transition-type none
    fi
  '';

  rectTheme = "window{border-radius:0px;}mainbox{border-radius:0px;}inputbar{border-radius:0px;}listview{border-radius:0px;}element{border-radius:0px;}";

  launcher = pkgs.writeShellScriptBin "launcher" ''
    if ${pkgs.procps}/bin/pidof rofi >/dev/null; then
      ${pkgs.procps}/bin/pkill rofi
      exit 0
    fi

    case "''${1:-drun}" in
      drun)
        rofi_theme="''${XDG_CONFIG_HOME:-$HOME/.config}/rofi/launchers/type-2/style-2.rasi"
        r_override="${rectTheme}entry{placeholder:'Search Applications...';}listview{lines:9;}"
        ${pkgs.rofi}/bin/rofi -show drun -theme-str "$r_override" -theme "$rofi_theme"
        ;;
      window)
        rofi_theme="''${XDG_CONFIG_HOME:-$HOME/.config}/rofi/launchers/type-4/style-4.rasi"
        r_override="${rectTheme}entry{placeholder:'Search Windows...';}listview{lines:12;}"
        ${pkgs.rofi}/bin/rofi -show window -theme-str "$r_override" -theme "$rofi_theme"
        ;;
      file)
        rofi_theme="''${XDG_CONFIG_HOME:-$HOME/.config}/rofi/launchers/type-2/style-2.rasi"
        r_override="${rectTheme}entry{placeholder:'Search Files...';}listview{lines:8;}"
        ${pkgs.rofi}/bin/rofi -show filebrowser -theme-str "$r_override" -theme "$rofi_theme"
        ;;
      tmux)
        rofi_theme="''${XDG_CONFIG_HOME:-$HOME/.config}/rofi/launchers/type-4/style-4.rasi"
        r_override="${rectTheme}entry{placeholder:'Search Tmux Sessions...';}listview{lines:15;}"
        session=$(tmux ls -F '#{session_name}: #{session_path} (#{session_windows} windows)' 2>/dev/null |
          ${pkgs.rofi}/bin/rofi -dmenu -i -theme-str "$r_override" -theme "$rofi_theme" | cut -d: -f1)
        if [ -n "''${session:-}" ]; then
          exec ${lib.getExe pkgs.ghostty} --wait-after-command=true -e tmux attach -t "$session"
        fi
        ;;
      wallpaper)
        rofi_theme="''${XDG_CONFIG_HOME:-$HOME/.config}/rofi/launchers/wallpaper-select.rasi"
        r_override="${rectTheme}entry{placeholder:'Search Wallpapers...';}"
        CHOICE=$(${lib.getExe pkgs.fd} --type f -e jpg -e jpeg -e png -e webp -e gif -e jxl . "${wallpaperDir}" --exec basename {} |
          while IFS= read -r A; do printf '%s\0icon\x1f%s/%s.jpg\n' "$A" "${wallpaperThumbs}" "''${A%.*}"; done |
          ${pkgs.rofi}/bin/rofi -dmenu -i -theme-str "$r_override" -theme "$rofi_theme")
        [ -n "$CHOICE" ] && ${pkgs.awww}/bin/awww img "${wallpaperDir}/$CHOICE" \
          --transition-step 90 --transition-duration 1 --transition-fps 60 --transition-type wipe
        ;;
      emoji)
        rofi_theme="''${XDG_CONFIG_HOME:-$HOME/.config}/rofi/launchers/type-4/style-4.rasi"
        r_override="${rectTheme}entry{placeholder:'Search Emojis...';}listview{lines:15;}"
        ${pkgs.rofi}/bin/rofi -modi emoji -show emoji -theme "$rofi_theme" -theme-str "$r_override"
        ;;
      *)
        echo "usage: launcher [drun|window|file|tmux|wallpaper|emoji]" >&2
        exit 2
        ;;
    esac
  '';

  screenshot = pkgs.writeShellScriptBin "screenshot" ''
    swpy_dir="''${XDG_CONFIG_HOME:-$HOME/.config}/swappy"
    save_dir="''${XDG_PICTURES_DIR:-$HOME/Pictures}/Screenshots"
    mkdir -p "$save_dir" "$swpy_dir"

    save_file="$(date +'%y%m%d_%Hh%Mm%Ss_screenshot.png')"
    cat >"$swpy_dir/config" <<EOF
    [Default]
    save_dir=$save_dir
    save_filename_format=$save_file
    EOF

    case "''${1:-s}" in
      p)  ${pkgs.grimblast}/bin/grimblast save screen - | ${pkgs.swappy}/bin/swappy -f - ;;
      s)  ${pkgs.grimblast}/bin/grimblast save area - | ${pkgs.swappy}/bin/swappy -f - ;;
      sf) ${pkgs.grimblast}/bin/grimblast --freeze save area - | ${pkgs.swappy}/bin/swappy -f - ;;
      m)  ${pkgs.grimblast}/bin/grimblast save output - | ${pkgs.swappy}/bin/swappy -f - ;;
      *)  echo "usage: screenshot [p|s|sf|m]" >&2; exit 2 ;;
    esac

    if [ -f "$save_dir/$save_file" ]; then
      ${pkgs.libnotify}/bin/notify-send -a Screenshot -i "$save_dir/$save_file" \
        "Screenshot Saved" "$save_file"
    fi
  '';

  clipmanager = pkgs.writeShellScriptBin "clipmanager" ''
    tmp_dir="/tmp/cliphist_rofi_previews"
    trap 'rm -rf "$tmp_dir"' EXIT
    mkdir -p "$tmp_dir"

    read -r -d "" gawk_prog <<'EOF' || true
    /^[0-9]+\s<meta http-equiv=/ { next }
    match($0, /^([0-9]+)\s(\[\[\s)?binary.*(jpg|jpeg|png|bmp)/, grp) {
        system("${pkgs.cliphist}/bin/cliphist decode " grp[1] " > " tmp_dir "/" grp[1] "." grp[3])
        print $0 "\0icon\x1f" tmp_dir "/" grp[1] "." grp[3]
        next
    }
    1
    EOF

    while true; do
      result=$(
        ${pkgs.rofi}/bin/rofi -dmenu \
          -kb-custom-1 "Control-Delete" \
          -kb-custom-2 "Alt-Delete" \
          -theme-str "${rectTheme}" \
          -theme "$HOME/.config/rofi/launchers/type-1/style-6.rasi" \
          < <(${pkgs.cliphist}/bin/cliphist list | ${pkgs.gawk}/bin/gawk -v tmp_dir="$tmp_dir" "$gawk_prog")
      )
      case "$?" in
        1) exit ;;
        0)
          [ -z "$result" ] && continue
          ${pkgs.cliphist}/bin/cliphist decode <<<"$result" | ${pkgs.wl-clipboard}/bin/wl-copy
          exit
          ;;
        10) ${pkgs.cliphist}/bin/cliphist delete <<<"$result" ;;
        11) ${pkgs.cliphist}/bin/cliphist wipe ;;
      esac
    done
  '';

  screen-record = pkgs.writeShellScriptBin "screen-record" ''
    dir="''${XDG_VIDEOS_DIR:-$HOME/Videos}/screen-record"
    mkdir -p "$dir"
    timestamp=$(date +"%Y%m%d_%Hh%Mm%Ss")

    if ${pkgs.procps}/bin/pidof wf-recorder >/dev/null; then
      ${pkgs.procps}/bin/pkill wf-recorder
      ${pkgs.libnotify}/bin/notify-send -e -t 2500 -u low "Recording Finished" \
        "Saved to $dir/recording_''${timestamp}.mp4"
      exit 0
    fi

    case "''${1:-a}" in
      a) REGION=$(${pkgs.slurp}/bin/slurp) ;;
      m) REGION=$(${pkgs.slurp}/bin/slurp -o) ;;
      *) echo "usage: screen-record [a|m]" >&2; exit 2 ;;
    esac

    [ -z "$REGION" ] && exit 0
    ${pkgs.libnotify}/bin/notify-send -e -t 2500 -u low "Recording Started" "$dir/recording_''${timestamp}.mp4"
    ${pkgs.wf-recorder}/bin/wf-recorder --audio -g "$REGION" -f "$dir/recording_''${timestamp}.mp4"
  '';

  gamemode = pkgs.writeShellScriptBin "gamemode" ''
    state=$(hyprctl getoption animations:enabled | ${pkgs.gnused}/bin/sed -n '1p' | ${pkgs.gawk}/bin/awk '{print $2}')
    if [ "$state" = 1 ]; then
      hyprctl eval 'hl.config({ animations = { enabled = false }, decoration = { rounding = 0, shadow = { enabled = false }, blur = { enabled = false } }, general = { gaps_in = 0, gaps_out = 0, border_size = 1 } })' >/dev/null
      ${pkgs.libnotify}/bin/notify-send -t 2000 "Game Mode" "Animations & blur disabled"
    else
      hyprctl reload -q
      ${pkgs.libnotify}/bin/notify-send -t 2000 "Game Mode" "Visual effects restored"
    fi
  '';

  keyboardswitch = pkgs.writeShellScriptBin "keyboardswitch" ''
    hyprctl switchxkblayout all next
    layMain=$(hyprctl -j devices | ${pkgs.jq}/bin/jq -r '.keyboards[] | select(.main == true) | .active_keymap' | head -n1)
    ${pkgs.libnotify}/bin/notify-send -a "System" -r 91190 -t 800 -i "$HOME/.config/hypr/icons/keyboard.svg" "''${layMain:-Keyboard}"
  '';

  zoom = pkgs.writeShellScriptBin "zoom" ''
    current_zoom=$(hyprctl getoption cursor:zoom_factor -j | ${pkgs.jq}/bin/jq -r '.float')
    case "''${1:-reset}" in
      in)
        new_zoom=$(echo "$current_zoom + 1.0" | ${pkgs.bc}/bin/bc)
        (( $(echo "$new_zoom > 5.0" | ${pkgs.bc}/bin/bc -l) )) && new_zoom=5.0
        ;;
      out)
        new_zoom=$(echo "$current_zoom - 1.0" | ${pkgs.bc}/bin/bc)
        (( $(echo "$new_zoom < 1.0" | ${pkgs.bc}/bin/bc -l) )) && new_zoom=1.0
        ;;
      reset) new_zoom=1.0 ;;
      *) echo "usage: zoom {in|out|reset}" >&2; exit 2 ;;
    esac
    hyprctl eval "hl.config({ cursor = { zoom_factor = $new_zoom } })" >/dev/null
  '';

  keybinds-yad = pkgs.writeShellScriptBin "keybinds-yad" ''
    ${pkgs.procps}/bin/pkill rofi 2>/dev/null || true
    if ${pkgs.procps}/bin/pidof yad >/dev/null; then
      ${pkgs.procps}/bin/pkill yad
      exit 0
    fi

    ${pkgs.yad}/bin/yad \
      --center \
      --title="Hyprland Keybinds (Rift-style + Desktop)" \
      --no-buttons \
      --list \
      --width=780 \
      --height=900 \
      --column=Key: \
      --column=Action: \
      "ALT + H/J/K/L" "Move focus left/down/up/right" \
      "ALT + Tab / N / P" "Cycle windows forward / backward" \
      "ALT + 1..9 / 0" "Switch to workspace 1..10" \
      "ALT + SHIFT + 1..9 / 0" "Move window to workspace 1..10" \
      "ALT + SHIFT + H/J/K/L" "Move / swap window directionally" \
      "ALT + SHIFT + B / N" "Switch to prev / next workspace" \
      "ALT + R" "Enter resize mode (H/J/K/L, Esc/Return exits)" \
      "ALT + SHIFT + P" "Toggle floating window" \
      "ALT + SHIFT + Return / M" "Toggle fullscreen" \
      "ALT + SHIFT + F" "Maximize within gaps" \
      "ALT + G" "Toggle tabbed/stacked group" \
      "ALT + [ / ]" "Cycle windows inside group" \
      "ALT + O" "Toggle split orientation" \
      "ALT + T / W" "Switch layout (dwindle / master)" \
      "ALT + Return" "Promote window to master" \
      "ALT + SHIFT + R" "Reload Hyprland config" \
      "ALT + Space / SUPER + A" "App launcher (rofi)" \
      "ALT + SHIFT + Space" "Window switcher (rofi)" \
      "SUPER + Return / T" "Launch Ghostty terminal" \
      "SUPER + E" "Launch Yazi in Ghostty" \
      "SUPER + SHIFT + E" "Launch Thunar file manager" \
      "SUPER + F" "Launch Firefox" \
      "SUPER + C" "Launch Neovim in Ghostty" \
      "SUPER + V" "Clipboard history (cliphist)" \
      "SUPER + Z" "Emoji picker" \
      "SUPER + M" "Rofi Music player (mpv)" \
      "SUPER + SHIFT + W" "Wallpaper selector" \
      "SUPER + SHIFT + N" "Notification center (swaync)" \
      "SUPER + P / CTRL+P" "Screenshot region / frozen region" \
      "SUPER + Print / ALT+P" "Screenshot monitor / all screens" \
      "SUPER + SHIFT + R / CTRL+R" "Screen record area / monitor" \
      "SUPER + CTRL + C" "Color picker (hex)" \
      "SUPER + ALT + L" "Lock screen (hyprlock)" \
      "SUPER + Backspace" "Power menu (wlogout)" \
      "SUPER + Q / ALT+F4" "Close / force kill window" \
      "SUPER + /" "Show this keybinds sheet"
  '';

  waybar-tailscale = pkgs.writeShellScriptBin "waybar-tailscale" ''
    export PATH="${
      lib.makeBinPath [
        pkgs.coreutils
        pkgs.jq
        pkgs.gnused
        pkgs.wl-clipboard
      ]
    }:/run/current-system/sw/bin:$PATH"

    if [ "''${1:-}" = "--copy" ]; then
      ip=$(tailscale ip -4 2>/dev/null | head -n1 || true)
      [ -n "$ip" ] && printf '%s' "$ip" | wl-copy
      exit 0
    fi

    json=$(tailscale status --json 2>/dev/null || true)
    if [ -z "$json" ]; then
      printf '{"text":"󰖂 OFF","class":"disabled","tooltip":"Tailscale unavailable"}\n'
      exit 0
    fi

    state=$(printf '%s' "$json" | jq -r '.BackendState // "Stopped"')
    if [ "$state" = "Running" ]; then
      ip=$(printf '%s' "$json" | jq -r '.TailscaleIPs[0] // ""')
      dns=$(printf '%s' "$json" | jq -r '.Self.DNSName // ""' | sed 's/\.$//')
      peers=$(printf '%s' "$json" | jq -r --arg nl $'\n' '[.Peer[]? | select(.Online == true) | "\(.HostName) (\(.TailscaleIPs[0] // "?"))"] | join($nl)')
      tooltip="$dns ($ip)"
      [ -n "$peers" ] && tooltip="''${tooltip}"$'\n\n'"Online peers:"$'\n'"''${peers}"
      jq -cn --arg text "󰖂 TS" --arg cls "enabled" --arg tip "$tooltip" \
        '{text:$text, class:$cls, tooltip:$tip}'
    else
      jq -cn --arg text "󰖂 OFF" --arg cls "disabled" --arg tip "Tailscale: $state" \
        '{text:$text, class:$cls, tooltip:$tip}'
    fi
  '';

  batterynotify = pkgs.writeShellScriptBin "batterynotify" ''
    shopt -s nullglob
    bats=(/sys/class/power_supply/BAT*)
    [ ''${#bats[@]} -eq 0 ] && exit 0

    prev_status=""
    last_notified=-1

    while true; do
      total_cap=0
      count=0
      status="Unknown"
      for b in /sys/class/power_supply/BAT*; do
        [ -r "$b/capacity" ] || continue
        cap=$(<"$b/capacity")
        status=$(<"$b/status")
        total_cap=$((total_cap + cap))
        count=$((count + 1))
      done
      [ "$count" -eq 0 ] && sleep 30 && continue
      pct=$((total_cap / count))

      if [ "$status" != "$prev_status" ]; then
        prev_status="$status"
        if [ "$status" = "Discharging" ]; then
          ${pkgs.libnotify}/bin/notify-send -a "Power" -r 54321 -t 4000 "Charger Unplugged" "Battery at $pct%"
        elif [ "$status" = "Charging" ]; then
          ${pkgs.libnotify}/bin/notify-send -a "Power" -r 54321 -t 4000 "Charger Connected" "Battery at $pct%"
        fi
      fi

      if [ "$status" = "Discharging" ] && [ "$pct" -le 15 ] && [ "$pct" != "$last_notified" ]; then
        last_notified="$pct"
        ${pkgs.libnotify}/bin/notify-send -a "Power" -r 54322 -u critical "Battery Low" "Battery at $pct%. Connect charger."
      fi

      sleep 30
    done
  '';

  rofimusic = pkgs.writeShellScriptBin "rofimusic" ''
    if ${pkgs.procps}/bin/pidof rofi >/dev/null; then
      ${pkgs.procps}/bin/pkill rofi
      exit 0
    fi

    iDIR="$HOME/.config/hypr/icons"

    declare -A menu_options=(
      ["Lofi Radio ☕🎶"]="https://play.streamafrica.net/lofiradio"
      ["Chillhop ☕🎶"]="https://stream.zeno.fm/fyn8eh3h5f8uv"
      ["SmoothChill ☕🎶"]="https://media-ssl.musicradio.com/SmoothChill"
      ["Dance 📻🎶"]="https://dancewave.online:443/dance.mp3"
      ["Pop 📻🎶"]="https://youtube.com/playlist?list=PLMC9KNkIncKtPzgY-5rmhvj7fax8fdxoj"
      ["Rock 📻🎶"]="https://www.youtube.com/playlist?list=PL6Lt9p1lIRZ311J9ZHuzkR5A3xesae2pk"
      ["Ghibli Music 🎻🎶"]="https://youtube.com/playlist?list=PLNi74S754EXbrzw-IzVhpeAaMISNrzfUy"
    )

    if ${pkgs.procps}/bin/pkill mpv 2>/dev/null; then
      ${pkgs.libnotify}/bin/notify-send -e -t 2500 -u low -i "$iDIR/music.png" "Music" "Playback stopped"
      exit 0
    fi

    r_override="${rectTheme}entry{placeholder:'Search Music...';}listview{lines:10;}"
    choice=$(printf "%s\n" "''${!menu_options[@]}" |
      ${pkgs.rofi}/bin/rofi -dmenu -i -theme-str "$r_override" -theme "$HOME/.config/rofi/launchers/type-2/style-2.rasi")
    [ -z "$choice" ] && exit 0

    link="''${menu_options[$choice]}"
    ${pkgs.libnotify}/bin/notify-send -e -t 2500 -u normal -i "$iDIR/music.png" "Playing now" "$choice"
    if [[ $link == *playlist* ]]; then
      exec ${pkgs.mpv}/bin/mpv --vid=no --shuffle "$link"
    else
      exec ${pkgs.mpv}/bin/mpv "$link"
    fi
  '';
in
{
  inherit
    batterynotify
    clipmanager
    gamemode
    keybinds-yad
    keyboardswitch
    launcher
    rofimusic
    screen-record
    screenshot
    wallpaper
    waybar-tailscale
    zoom
    ;

  all = [
    batterynotify
    clipmanager
    gamemode
    keybinds-yad
    keyboardswitch
    launcher
    rofimusic
    screen-record
    screenshot
    wallpaper
    waybar-tailscale
    zoom
  ];
}
