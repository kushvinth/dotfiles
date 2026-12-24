{
  config,
  lib,
  pkgs,
  ...
}:
let
  home = "/home/dev";
  timesyncPort = 1024;
in
{
  # Clock after Mac sleep: vfkit --timesync talks to qemu-ga over vsock.
  services.qemuGuest.enable = true;
  systemd.services.qemu-guest-agent = {
    wantedBy = [ "multi-user.target" ];
    serviceConfig.ExecStart = lib.mkForce "${config.services.qemuGuest.package}/bin/qemu-ga --statedir /run/qemu-ga -m vsock-listen -p 4294967295:${toString timesyncPort}";
  };

  services.journald.settings.Journal = {
    Storage = "volatile";
    RuntimeMaxUse = "16M";
  };

  # Idle auto-stop: power off after 10 min with nobody connected, or 30 min when only a detached zellij is left.
  systemd.services.dev-idle-stop = {
    description = "Power off the dev VM when idle";
    path = [
      pkgs.procps
      pkgs.coreutils
      pkgs.gawk
      config.systemd.package
    ];
    serviceConfig.Type = "oneshot";
    script = ''
      [ -e /persist/no-idle-stop ] && exit 0
      d=/run/dev-idle
      mkdir -p "$d"
      attached=0 detached=0
      while read -r args; do
        case $args in
        sshd-session:\ dev@* | sshd:\ dev@*) attached=1 ;;
        *zellij*--server*) detached=1 ;;
        esac
      done < <(ps -eo args= || true)
      cpu=0
      for f in /sys/fs/cgroup/user.slice/user-501.slice/cpu.stat \
        /sys/fs/cgroup/system.slice/nix-daemon.service/cpu.stat; do
        v=$(awk '$1 == "usage_usec" { print $2 }' "$f" 2>/dev/null || true)
        cpu=$((cpu + ''${v:-0}))
      done
      prev=$(cat "$d/cpu" 2>/dev/null || echo "$cpu")
      echo "$cpu" >"$d/cpu"
      if ((attached || cpu - prev > 1200000)); then
        rm -f "$d/since"
        exit 0
      fi
      [ -e "$d/since" ] || { touch "$d/since"; exit 0; }
      limit=600
      ((detached)) && limit=1800
      age=$(($(date +%s) - $(stat -c %Y "$d/since")))
      if ((age >= limit)); then
        echo "idle for ''${age}s: powering off"
        systemctl poweroff
      fi
    '';
  };
  systemd.timers.dev-idle-stop = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "5min";
      OnUnitActiveSec = "1min";
    };
  };

  # Weekly `uv cache prune`, tracked by a stamp on /persist.
  systemd.services.dev-maintenance = {
    description = "Prune the uv cache weekly";
    unitConfig.RequiresMountsFor = "${home}/.cache ${home}/.local/state";
    path = [
      pkgs.uv
      pkgs.coreutils
    ];
    environment.HOME = home;
    serviceConfig = {
      Type = "oneshot";
      User = "dev";
      Group = "users";
      Nice = 10;
    };
    script = ''
      stamp=$HOME/.local/state/dev-maintenance/uv-prune
      if [ ! -e "$stamp" ] || (($(date +%s) - $(stat -c %Y "$stamp") >= 604800)); then
        uv cache prune
        mkdir -p "''${stamp%/*}"
        touch "$stamp"
      fi
    '';
  };
  systemd.timers.dev-maintenance = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "15min";
      OnUnitActiveSec = "1d";
    };
  };
}
