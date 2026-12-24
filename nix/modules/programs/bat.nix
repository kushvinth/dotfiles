{
  flake.modules.homeManager.bat = {
    programs.bat.enable = true;

    programs.zsh.shellAliases = {
      ## Easy Bat/Cat
      cat = "bat";
    };
  };
}
