{
  flake.modules.homeManager.git =
    {
      lib,
      pkgs,
      ...
    }:
    {
      programs.git = {
        enable = true;
        package = lib.mkDefault pkgs.git;
        signing.signByDefault = false;
        ignores = [ ".venv-linux/" ];
        settings.delta = {
          dark = true;
          syntax-theme = "Catppuccin Mocha";
          minus-style = "syntax #34293a";
          minus-emph-style = "bold syntax #53394c";
          plus-style = "syntax #2c3239";
          plus-emph-style = "bold syntax #404f4a";
          line-numbers-minus-style = "bold #f38ba8";
          line-numbers-plus-style = "bold #a6e3a1";
          line-numbers-zero-style = "#6c7086";
          line-numbers-left-style = "#6c7086";
          line-numbers-right-style = "#6c7086";
          hunk-header-line-number-style = "bold #a6adc8";
          file-style = "#cdd6f4";
          file-decoration-style = "#cdd6f4";
        };
        settings.credential = {
          "https://github.com".helper = [
            ""
            "!gh auth git-credential"
          ];
          "https://gist.github.com".helper = [
            ""
            "!gh auth git-credential"
          ];
        };
      };
    };
}
