{
  user,
  config,
  pkgs,
  ...
}:
let
  dots = "/home/${user}/.dots";
in
{
  home.packages = with pkgs; [
    claude-code
    codex
    opencode
    rtk
    gnhf

    asciinema
    asciinema-agg
    ffmpeg-headless

    playwright-mcp
    playwright-driver.browsers
  ];

  home.file = {
    ".config/opencode/opencode.jsonc".source =
      config.lib.file.mkOutOfStoreSymlink "${dots}/dot-config/opencode/opencode.jsonc";
    ".config/opencode/skills".source =
      config.lib.file.mkOutOfStoreSymlink "${dots}/dot-config/opencode/skills";
    ".config/opencode/command".source =
      config.lib.file.mkOutOfStoreSymlink "${dots}/dot-config/opencode/command";
  };
}
