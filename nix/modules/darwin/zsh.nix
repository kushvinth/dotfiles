{
  flake.modules.darwin.zsh =
    { config, lib, ... }:
    let
      brewPrefix = config.homebrew.prefix;
    in
    {
      home-manager.sharedModules = [
        (hm: {
          home.sessionVariables = {
            BORG_REPO = "${hm.config.home.homeDirectory}/LocalStorage/Developer/xtenik/backup";
            HOMEBREW_PREFIX = brewPrefix;
            HOMEBREW_CELLAR = "${brewPrefix}/Cellar";
            HOMEBREW_REPOSITORY = "${brewPrefix}/Library/.homebrew-is-managed-by-nix";
          };

          # Homebrew completions before compinit (PATH/prefix come from nix-darwin & sessionVariables).
          programs.zsh.initContent = lib.mkOrder 545 ''
            fpath=("${brewPrefix}/share/zsh/site-functions" $fpath)
          '';
        })
      ];
    };
}
