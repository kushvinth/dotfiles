{
  flake.modules.homeManager.starship =
    { config, lib, ... }:
    {
      home.sessionVariables = {
        STARSHIP_CONFIG = lib.mkForce "${config.xdg.configHome}/starship/starship.toml";
      };

      programs.starship = {
        enable = true;
        enableZshIntegration = true;
      };
    };
}
