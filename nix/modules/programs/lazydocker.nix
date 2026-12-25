{
  flake.modules.homeManager.lazydocker = {
    programs.zsh.shellAliases = {
      ## Easy LazyDocker
      ld = "lazydocker";
    };
  };
}
