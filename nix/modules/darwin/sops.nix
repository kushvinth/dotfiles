{
  flake.modules.darwin.sops = {
    sops = {
      defaultSopsFile = ../../secrets/daemon.yaml;
      age = {
        keyFile = "/var/lib/sops-nix/key.txt";
        sshKeyPaths = [ ];
      };
      gnupg.sshKeyPaths = [ ];
    };
  };
}
