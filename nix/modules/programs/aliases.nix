{
  flake.modules.homeManager.aliases =
    { lib, ... }:
    {
      programs.zsh = {
        shellAliases = {
          ## Basic Utils
          cls = "clear";

          ## Cloc Util
          gcloc = "g ls-files | cloc --list-file=-";

          # System monitoring
          df = "duf";
          du = "ncdu";
          ping = "gping";
          nettest = "gping google.com";

          byebye = "sudo shutdown -h now";
          resurrect = "sudo shutdown -r now"; # Reboot
          restart = "resurrect";

          # SSH
          mini = "ssh kushvinth@mini-pekka";
        };

        initContent = lib.mkOrder 1150 ''
          # Editor aliases — vi/vim → terminal, nvim → neovide GUI
          #alias vim="nvim"
          #alias nvim="neovide --frame none"

          ## Basic Utils
          #alias nv="nvim"

          # my jellyfin-mpv-shim
          # alias jellyfin-mpv-shim="uv run --with "git+https://github.com/kushvinth/jellyfin-mpv-shim.git[gui,discord]" jellyfin-mpv-shim"
          # install it like this pal uv tool install "git+https://github.com/kushvinth/jellyfin-mpv-shim.git[gui,discord]"
        '';
      };
    };
}
