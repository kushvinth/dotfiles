{
  flake.modules.homeManager.nix-index =
    { lib, ... }:
    {
      programs.zsh.initContent = lib.mkOrder 1000 ''
        # nix-index: "command not found" → suggests the nixpkgs package (or try `, <cmd>`).
        [[ -r /run/current-system/sw/etc/profile.d/command-not-found.sh ]] &&
          source /run/current-system/sw/etc/profile.d/command-not-found.sh
      '';
    };
}
