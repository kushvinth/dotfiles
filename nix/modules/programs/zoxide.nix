{
  flake.modules.homeManager.zoxide =
    { lib, ... }:
    {
      programs.zoxide = {
        enable = true;
        enableZshIntegration = true;
      };

      programs.zsh = {
        shellAliases = {
          # Zoxide
          cdd = "zi";
        };

        initContent = lib.mkOrder 1150 ''
          # Zoxide
          #alias cd="z"
        '';
      };
    };
}
