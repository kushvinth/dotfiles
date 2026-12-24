{ dotfilesLib, ... }:
{
  flake.modules.homeManager.packages =
    {
      config,
      pkgs,
      lib,
      ...
    }:
    let
      cfg = config.dotfiles.packages;
    in
    {
      options.dotfiles.packages = {
        dev.enable = lib.mkEnableOption "development toolchains and agent CLIs" // {
          default = true;
        };
        gui.enable = lib.mkEnableOption "Linux fonts and desktop GUI applications" // {
          default = true;
        };
      };

      config.home.packages =
        (dotfilesLib.packages.core pkgs)
        ++ lib.optionals cfg.dev.enable (dotfilesLib.packages.dev pkgs)
        ++ lib.optionals (pkgs.stdenv.hostPlatform.isLinux && cfg.gui.enable) (
          (dotfilesLib.fonts pkgs)
          ++ (with pkgs; [
            # Linux GUI apps (matching macOS system/cask apps)
            obsidian
            zed-editor
            postman
            prismlauncher
            qbittorrent
            wireshark
            gitkraken
            neovide
            ghostty
            vscode
            discord
            slack
            vlc
            dbeaver-bin
            telegram-desktop
          ])
        );
    };
}
