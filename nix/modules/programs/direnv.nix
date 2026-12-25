{
  flake.modules.homeManager.direnv = {
    programs.direnv = {
      enable = true;
      enableZshIntegration = true;
      nix-direnv.enable = true;
      stdlib = ''
        use_secret() {
          eval "$(sops-run --dotenv "$@")"
        }
      '';
    };
  };
}
