{ lib, ... }:
{
  boot.kernelModules = [ "vmw_vsock_virtio_transport" ];
  # sshd listens on vsock only (below); systemd's own vsock sshd generator would add a second socket.
  boot.kernelParams = [ "systemd.ssh_auto=no" ];

  # SSH only over vsock (devctl connects through vfkit's unix socket).
  services.openssh = {
    enable = true;
    startWhenNeeded = true;
    openFirewall = false;
    hostKeys = [
      {
        path = "/persist/ssh/ssh_host_ed25519_key";
        type = "ed25519";
      }
    ];
    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      AllowUsers = [ "dev" ];
      X11Forwarding = false;
      AllowAgentForwarding = false;
      AllowTcpForwarding = "local";
      AllowStreamLocalForwarding = "no";
    };
    extraConfig = ''
      AcceptEnv COLORTERM TZ GIT_AUTHOR_NAME GIT_AUTHOR_EMAIL GIT_COMMITTER_NAME GIT_COMMITTER_EMAIL
    '';
  };

  systemd.sockets.sshd.socketConfig.ListenStream = lib.mkForce [ "vsock::22" ];
  systemd.services.sshd-keygen = {
    after = [ "dev-persist-dirs.service" ];
    requires = [ "dev-persist-dirs.service" ];
  };
}
