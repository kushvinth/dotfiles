{
  flake.modules.homeManager.fzf =
    { lib, pkgs, ... }:
    let
      clipCmd =
        if pkgs.stdenv.hostPlatform.isDarwin then
          "pbcopy"
        else
          "if command -v wl-copy >/dev/null 2>&1; then wl-copy; else xclip -selection clipboard; fi";
    in
    {
      programs.fzf = {
        enable = true;
        enableZshIntegration = true;
      };

      programs.zsh = {
        shellAliases = {
          ## File Exploration
          search = "fzf --preview 'bat --color=always --style=numbers --line-range=:500 {}' | xargs nvim";

          # History
          hi = "historyShow";
          hx = "historyExec";
        };

        initContent = lib.mkOrder 1150 ''
          historyShow() {
            fc -ln 1 | fzf --tac --no-sort | tr -d '\n' | ${clipCmd}
            echo "Copied to clipboard"
          }

          historyExec() {
            local cmd=$(fc -ln 1 | fzf --tac --no-sort)
            [[ -n "$cmd" ]] && echo "→ $cmd" && eval "$cmd"
          }
        '';
      };
    };
}
