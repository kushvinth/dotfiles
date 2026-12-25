{ pkgs, ... }:
{
  # Network: vfkit NAT (vmnet), matched by driver so every guest and MAC gets the same config.
  networking = {
    useNetworkd = true;
    useDHCP = false;
    firewall.enable = false;
  };

  systemd.network.networks."10-vm" = {
    matchConfig.Driver = "virtio_net";
    # Tailscale's tunnel MTU: with an exit node on, the Mac routes guests
    # through it and bigger packets vanish (TLS resets, timeouts).
    linkConfig.MTUBytes = "1280";
    dhcpV4Config.ClientIdentifier = "mac";
    dhcpV4Config.UseDNS = false;
    networkConfig = {
      DHCP = "ipv4";
      IPv6AcceptRA = false;
      LinkLocalAddressing = "no";
    };
  };

  boot.kernel.sysctl = {
    "net.ipv6.conf.all.disable_ipv6" = 1;
    "net.ipv6.conf.default.disable_ipv6" = 1;
  };

  services.resolved.settings.Resolve = {
    DNS = "1.1.1.1#cloudflare-dns.com 9.9.9.9#dns.quad9.net 1.0.0.1#cloudflare-dns.com 149.112.112.112#dns.quad9.net";
    FallbackDNS = "";
    DNSOverTLS = "opportunistic";
    LLMNR = false;
    MulticastDNS = false;
  };

  # Defence in depth only: the Mac-side pf anchor (_host/pf.nix) is the wall.
  networking.nftables = {
    enable = true;
    tables.dev-egress = {
      family = "inet";
      content = ''
        set gw {
          type ipv4_addr
        }
        set private4 {
          type ipv4_addr
          flags interval
          elements = { 0.0.0.0/8, 10.0.0.0/8, 100.64.0.0/10, 169.254.0.0/16,
                       172.16.0.0/12, 192.168.0.0/16, 224.0.0.0/4, 255.255.255.255 }
        }
        chain output {
          type filter hook output priority 0; policy accept;
          oif lo accept
          ct state established,related accept
          ip daddr @gw meta l4proto { tcp, udp } th dport 53 accept
          ip daddr @gw udp dport 67 accept
          ip daddr 255.255.255.255 udp dport 67 accept
          ip daddr @private4 reject
          icmpv6 type { nd-router-solicit, nd-neighbor-solicit, nd-neighbor-advert } accept
          ip6 daddr { fc00::/7, fe80::/10, ff00::/8 } reject
        }
        chain input {
          type filter hook input priority 0; policy accept;
          iif lo accept
          ct state established,related accept
          ip saddr @gw accept
          udp sport 67 udp dport 68 accept
          ip saddr @private4 drop
          ip6 saddr { fc00::/7, fe80::/10 } drop
        }
      '';
    };
  };

  systemd.services.dev-egress-gw = {
    description = "Allow DNS/DHCP to the NAT gateway";
    after = [
      "network-online.target"
      "nftables.service"
    ];
    wants = [ "network-online.target" ];
    requires = [ "nftables.service" ];
    wantedBy = [ "multi-user.target" ];
    path = [
      pkgs.iproute2
      pkgs.nftables
      pkgs.gawk
      pkgs.coreutils
    ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      for _ in $(seq 60); do
        gw=$(ip -4 route show default | awk '{ print $3; exit }')
        if [ -n "$gw" ]; then
          nft add element inet dev-egress gw "{ $gw }"
          exit 0
        fi
        sleep 1
      done
      echo "no default route after 60s" >&2
      exit 1
    '';
  };
}
