{
  user,
  pkgs,
  dotfilesLib,
  ...
}:
{
  imports = [ ./agents.nix ];

  home = {
    username = user;
    homeDirectory = "/home/${user}";
    stateVersion = "26.05";

    packages =
      dotfilesLib.packages.core pkgs
      ++ (with pkgs; [
        ghostty.terminfo

        coreutils
        findutils
        gnugrep
        gnused
        gawk
        gnutar
        gzip
        rsync
        unzip
        less
        which
        procps
        man
        glibc.bin
        iproute2

        zsh
        oh-my-zsh
        fzf
        gping

        # Baseline toolchains (Rust from nixpkgs, not rustup)
        gh
        python3
        uv
        nodejs
        pnpm
        go
        rustc
        cargo
        rustfmt
        clippy
        rust-analyzer
        gcc
        gnumake
        cmake
        pkg-config

        # Language servers
        gopls
        lua-language-server
        pyright
        typescript-language-server
      ]);

    file.".oh-my-zsh".source = "${pkgs.oh-my-zsh}/share/oh-my-zsh";
  };

  programs.home-manager.enable = true;
}
