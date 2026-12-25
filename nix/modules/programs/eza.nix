{
  flake.modules.homeManager.eza = {
    programs.eza = {
      enable = true;
      enableZshIntegration = false;
    };

    programs.zsh.shellAliases = {
      # Files & navigation
      ls = "eza --icons";
      ll = "eza --icons -l";
    };
  };
}
