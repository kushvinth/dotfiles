{
  config,
  inputs,
  lib,
  pkgs,
  dotfilesLib,
  ...
}:
let
  user = "dev";
  home = "/home/${user}";
  nixLocate =
    inputs.nix-index-database.packages.${pkgs.stdenv.hostPlatform.system}.nix-index-with-small-db;
in
{
  imports = [
    inputs.microvm.nixosModules.microvm
    inputs.home-manager.nixosModules.home-manager
    ./storage.nix
    ./network.nix
    ./ssh.nix
    ./services.nix
    ./agents.nix
  ];

  system.stateVersion = "26.05";
  nixpkgs.config.allowUnfree = true;
  documentation.enable = false;

  # Same name in every guest; the project is visible from /workspace.
  networking.hostName = user;

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    extraSpecialArgs = {
      inherit
        user
        inputs
        dotfilesLib
        ;
    };
    users.${user} = {
      imports = [ ../_home/default.nix ];
    };
  };

  # No way up from dev: no sudo, no root login, locked root password.
  security.sudo.enable = false;
  users = {
    mutableUsers = false;
    allowNoPasswordLogin = true;
    users.root.hashedPassword = "!";
    users.${user} = {
      uid = 501;
      group = "users";
      inherit home;
      createHome = true;
      shell = pkgs.zsh;
      linger = true;
      hashedPassword = "!";
      extraGroups = lib.mkForce [ ];
      # Public half of ~/.local/state/devvm/ssh/id_ed25519 on the Mac (devctl).
      openssh.authorizedKeys.keyFiles = [ ../devvm_ssh.pub ];
    };
  };

  programs.zsh = {
    enable = true;
    enableGlobalCompInit = false;
    shellInit = ''
      [[ :$PATH: == *:/run/current-system/sw/bin:* ]] || PATH=$PATH:/run/current-system/sw/bin
      # Missing command: say which nixpkgs package has it.
      command_not_found_handler() {
        local p=''${''${(f)"$(${nixLocate}/bin/nix-locate --minimal --whole-name --at-root "/bin/$1" 2>/dev/null)"}[1]}
        p=''${p%.out}
        if [[ -n $p ]]; then
          print -u2 "$1: not installed. Try: nix shell nixpkgs#$p -c $1   (or add it to the project's flake)"
        else
          print -u2 "zsh: command not found: $1"
        fi
        return 127
      }
    '';
  };

  environment.variables = {
    ZDOTDIR = "${home}/.config/zsh";
    HISTFILE = "${home}/.history/zsh_history";
    EDITOR = "nvim";
    ZELLIJ_CONFIG_DIR = "${home}/.agents/dev/zellij";
  };

  programs.git = {
    enable = true;
    lfs.enable = true;
    config.init.defaultBranch = "main";
    config.pull.rebase = false;
    config.core.excludesFile = "${pkgs.writeText "dev-gitignore" ".venv-linux/\n"}";
    config.credential = {
      "https://github.com".helper = "!gh auth git-credential";
      "https://gist.github.com".helper = "!gh auth git-credential";
    };
  };

  programs.nix-ld.enable = true;

  nix = {
    channel.enable = false;
    settings = dotfilesLib.nixSettings // {
      trusted-users = lib.mkForce [ "root" ];
      flake-registry = "";
    };
    registry.nixpkgs.to = {
      type = "path";
      path = "${inputs.nixpkgs}";
    };
  };
}
