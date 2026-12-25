{ lib, pkgs, ... }:
let
  anchor = "com.apple/250.devvm";
  statusFile = "/var/run/devvm-pf.status";
  vmnetPlist = "/Library/Preferences/SystemConfiguration/com.apple.vmnet.plist";

  # NOTE: Apple does not treat pf as an API. macOS updates (and anything
  # that reloads /etc/pf.conf without the com.apple anchor point) can reset
  # it. This daemon re-applies the rules every 30 s and devctl refuses to
  # boot a VM unless its status file is fresh and says "loaded".
  pfScript = pkgs.writeShellApplication {
    name = "devvm-pf";
    runtimeInputs = [ pkgs.coreutils ];
    text = ''
      status=${statusFile}
      tokenf=/var/run/devvm-pf.token
      anchor=${anchor}
      plist=${vmnetPlist}

      report() {
        printf '%s %s %s\n' "$1" "$(date +%s)" "$2" >"$status.tmp"
        chmod 0644 "$status.tmp"
        mv -f "$status.tmp" "$status"
      }
      fail() {
        report failed "$*"
        echo "devvm-pf: $*" >&2
        exit 1
      }

      # vmnet's shared (NAT) subnet: a Mac setting, 192.168.64.0/24 by default.
      gw=192.168.64.1 mask=255.255.255.0
      if [[ -r $plist ]]; then
        v=$(/usr/libexec/PlistBuddy -c 'Print :Shared_Net_Address' "$plist" 2>/dev/null) && gw=$v
        v=$(/usr/libexec/PlistBuddy -c 'Print :Shared_Net_Mask' "$plist" 2>/dev/null) && mask=$v
      fi
      [[ $gw =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)\.([0-9]+)$ ]] || fail "bad vmnet address: $gw"
      g=("''${BASH_REMATCH[@]:1}")
      [[ $mask =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)\.([0-9]+)$ ]] || fail "bad vmnet mask: $mask"
      m=("''${BASH_REMATCH[@]:1}")
      prefix=0
      n4=()
      for i in 0 1 2 3; do
        o=''${m[i]}
        while ((o & 128)); do
          prefix=$((prefix + 1))
          o=$(((o << 1) & 255))
        done
        n4+=($((g[i] & m[i])))
      done
      subnet=''${n4[0]}.''${n4[1]}.''${n4[2]}.''${n4[3]}/$prefix

      # vmnet's bridges (bridge100 for the first VM, more if needed).
      bridges=$(/sbin/ifconfig -l | tr ' ' '\n' | grep -E '^bridge1[0-9]{2}$' | tr '\n' ' ' || true)
      bridges="{ bridge100 ''${bridges} }"

      rules=$(
        cat <<EOF
      # devvm (nix/modules/dev/_host/pf.nix): guests on $subnet get the
      # internet, DNS and DHCP from the gateway, and nothing else local.
      table <devvm_local> const { 0.0.0.0/8, 10.0.0.0/8, 100.64.0.0/10, 127.0.0.0/8, 169.254.0.0/16, 172.16.0.0/12, 192.168.0.0/16, 224.0.0.0/4, 255.255.255.255 }
      # The Mac may reach dev servers in a guest; replies match this state.
      pass out quick inet from any to $subnet keep state
      pass in quick inet proto { udp tcp } from $subnet to $gw port 53 keep state
      pass in quick inet proto udp from { $subnet 0.0.0.0 } port 68 to { $gw 255.255.255.255 } port 67 keep state
      block return in quick inet from $subnet to <devvm_local>
      block return in quick inet from $subnet to self
      block return in quick on $bridges inet6 from any to { fc00::/7 fe80::/10 ff00::/8 }
      block return in quick on $bridges inet6 from any to self
      EOF
      )

      # Guest-to-guest traffic is bridged inside vmnet; ask the bridge to
      # pass it through pf too (best effort; the guests' nftables also
      # drop it).
      /usr/sbin/sysctl -w net.link.bridge.pfil_member=1 net.link.bridge.pfil_bridge=1 >/dev/null 2>&1 || true

      /sbin/pfctl -s rules 2>/dev/null | grep -qF 'anchor "com.apple/*"' ||
        fail "the main pf ruleset has no com.apple/* anchor point (was /etc/pf.conf replaced?)"
      printf '%s\n' "$rules" | /sbin/pfctl -q -a "$anchor" -f - || fail "pfctl rejected the $anchor rules"

      # Our own enable reference: pf stays on even if another tool drops
      # its token (pfctl -X).
      token=$(cat "$tokenf" 2>/dev/null || true)
      if [[ -z $token ]] || ! /sbin/pfctl -s References 2>/dev/null | grep -qw -- "$token"; then
        token=$(/sbin/pfctl -E 2>&1 | sed -n 's/.*Token : \([0-9][0-9]*\).*/\1/p')
        [[ -n $token ]] || fail "pfctl -E returned no token"
        printf '%s\n' "$token" >"$tokenf"
      fi

      /sbin/pfctl -s info 2>/dev/null | grep -q 'Status: Enabled' || fail "pf is not enabled"
      n=$(/sbin/pfctl -a "$anchor" -s rules 2>/dev/null | grep -c . || true)
      ((n > 0)) || fail "the $anchor anchor has no rules"
      report loaded "subnet=$subnet gw=$gw rules=$n token=$token"

      # A Tailscale exit node without LAN access moves vmnet's subnet route to
      # its tunnel, and macOS drops it when the exit node goes off: replies
      # never reach the guest. Put it back. Not part of the wall, so a failure
      # here doesn't block boots.
      on_bridge() { /sbin/route -n get "''${subnet%/*}" 2>/dev/null | grep -q "interface: $1\$"; }
      for b in $(/sbin/ifconfig -l); do
        [[ $b == bridge1[0-9][0-9] ]] || continue
        /sbin/ifconfig "$b" | grep -qF "inet $gw " || continue
        on_bridge "$b" && continue
        /sbin/route -n delete -net "$subnet" >/dev/null 2>&1 || true
        /sbin/route -n add -net "$subnet" -interface "$b" || true
        on_bridge "$b" || echo "devvm-pf: can't restore the $subnet route on $b" >&2
      done
    '';
  };
in
{
  launchd.daemons.devvm-pf = {
    # Use `command` (not raw ProgramArguments) so nix-darwin wraps it with
    # `/bin/wait4path /nix/store`: otherwise RunAtLoad races the /nix/store
    # mount at boot, exits 78 (EX_CONFIG), and launchd penalty-boxes it.
    command = lib.getExe pfScript;
    serviceConfig = {
      RunAtLoad = true;
      StartInterval = 30;
      WatchPaths = [ vmnetPlist ];
      StandardOutPath = "/var/log/devvm-pf.log";
      StandardErrorPath = "/var/log/devvm-pf.log";
    };
  };
}
