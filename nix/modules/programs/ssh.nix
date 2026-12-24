{
  flake.modules.homeManager.ssh =
    { lib, pkgs, ... }:
    {
      programs.ssh = {
        enable = true;
        enableDefaultConfig = false;
        includes = lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
          "~/.orbstack/ssh/config"
        ];
        settings = {
          "*" = {
            AddKeysToAgent = "no";
            IdentitiesOnly = true;
            KexAlgorithms = "mlkem768x25519-sha256,sntrup761x25519-sha512,sntrup761x25519-sha512@openssh.com,curve25519-sha256,curve25519-sha256@libssh.org";
            PubkeyAcceptedAlgorithms = "ssh-ed25519,ssh-ed25519-cert-v01@openssh.com,sk-ssh-ed25519@openssh.com,sk-ssh-ed25519-cert-v01@openssh.com";
          };
          "mini-old" = {
            HostName = "100.78.136.89";
            User = "kushvinth";
          };
          "192.168.1.244".User = "kushvinth";
          "100.78.136.89".User = "kushvinth";
          "github.com".IdentityFile = "~/.ssh/id_ed25519_github";
          "storagebox" = {
            HostName = "u583675-sub12.your-storagebox.de";
            Port = 23;
            User = "u583675-sub12";
            IdentityFile = "~/.ssh/storagebox_ed25519";
          };
          "codeberg.org" = {
            HostName = "codeberg.org";
            User = "git";
            IdentityFile = "~/.ssh/id_ed25519_codeberg";
            IdentitiesOnly = true;
          };
          "oracle-old" = {
            HostName = "129.225.66.20";
            User = "opc";
            IdentityFile = "~/.ssh/oracle.key";
            IdentitiesOnly = true;
          };
          "oracle" = {
            HostName = "100.64.0.1";
            User = "kushvinth";
            IdentityFile = "~/.ssh/id_ed25519";
            IdentitiesOnly = true;
          };
          "mini" = {
            HostName = "100.64.0.2";
            User = "kushvinth";
          };
          "nixos" = {
            HostName = "100.64.0.9";
            User = "kushvinth";
          };
        };
      };
    };
}
