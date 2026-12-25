{
  flake.modules.homeManager.zellij =
    { lib, ... }:
    {
      programs.zellij = {
        enable = true;
        # Built-in zsh integration runs unconditionally (including SSH/IDE/non-TTY).
        enableZshIntegration = false;
      };

      programs.zsh = {
        shellAliases = {
          # Zellij Stuff
          zel = "zellij";
          zell = "zel attach --create lockin";

          ## Zellij Run/Edit
          zr = "zellij -s lockin run --";
          zra = "zellij -s lockin run --close-on-exit --";
          ze = "zellij -s lockin edit";
        };

        initContent = lib.mkOrder 1500 ''
          # Every new Ghostty shell on the Mac starts a new zellij session (`command`
          # skips the per-directory `zellij` function). Skips zellij panes, ssh,
          # IDE terminals and non-tty shells. Detach to get a plain shell.
          if [[ -o interactive && -t 0 && -t 1 && -z $ZELLIJ$ZELLIJ_SESSION_NAME$_zellij_autostarted && -z $SSH_CONNECTION \
            && $OSTYPE == darwin* && $TERM_PROGRAM == ghostty && $(ps -o comm= -p $PPID) != *zellij* ]] \
            && (( $+commands[zellij] )); then
            export _zellij_autostarted=1 # once per shell: a `zshrc` reload must not relaunch it
            command zellij
          fi
        '';
      };
    };
}
