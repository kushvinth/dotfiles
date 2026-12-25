{
  flake.modules.darwin.aliases =
    { lib, ... }:
    {
      home-manager.sharedModules = [
        {
          programs.zsh = {
            shellAliases = {
              ss = "yazi $HOME/LocalStorage/Screenshot";

              # Copy Alias
              pwdc = "pwd | pbcopy";

              # Editor aliases — vi/vim → terminal, nvim → neovide GUI
              vi = "/usr/bin/vim";

              # Darwin Utils
              # Stuff I never really use but cannot delete either because of http://xkcd.com/530/
              stfu = "osascript -e 'set volume output muted true'";
              pumpitup = "osascript -e 'set volume output volume 100'";
              moon = ''osascript -e 'tell application "Macs Fan Control" to activate' '';
              earth = ''osascript -e 'tell application id "com.crystalidea.macsfancontrol" to quit' 2>/dev/null'';

              zzz = "pmset sleepnow"; # Sleep

              # AeroSpace
              ff = "aerospace_windows";

              # DNS-Flush
              dnsflush = "sudo dscacheutil -flushcache && sudo killall -HUP mDNSResponder";
            };

            initContent = lib.mkOrder 1150 ''
              # AeroSpace
              aerospace_windows() {
                aerospace list-windows --all | fzf --bind 'enter:execute(bash -c "aerospace focus --window-id {1}")+abort'
              }

              # YT-DLP
              function yt() {
                local link=""
                local output_dir="$HOME/LocalStorage/YT-DLP"

                mkdir -p "$output_dir"

                if [ -n "$1" ] && echo "$1" | grep -qE "^https?://"; then
                  link="$1"
                  shift
                elif [ -n "$1" ] && [ -f "$1" ]; then
                  link="$1"
                  shift
                elif pbpaste | grep -qE "^https?://"; then
                  link="$(pbpaste)"
                else
                  echo "Refusing to download. No link or file provided." >&2
                  return 1
                fi

                local args=(
                  --format "bestvideo[vcodec^=avc]+bestaudio[acodec^=mp4a]/bestvideo+bestaudio/best"
                  ## This is ⬇️⬇️⬇️⬇️ The better format but i will have to use VLC (which doesn't have the best UI)
                  # --format "bestvideo+bestaudio/best"

                  --merge-output-format mp4
                  --audio-quality 0
                  --embed-thumbnail
                  --embed-subs
                  --sub-langs "all"
                  --output "$output_dir/%(title)s.%(ext)s"
                )

                yt-dlp "''${args[@]}" "$link" "$@" || \
                yt-dlp --cookies-from-browser=zen "''${args[@]}" "$link" "$@"
                open $HOME/LocalStorage/YT-DLP
              }
            '';
          };
        }
      ];
    };
}
