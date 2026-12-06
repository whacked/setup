# lan-dyndns — self-register <hostName>.<zone> on the LAN DNS server (DSM DNS
# Server on the DiskStation) via TSIG-signed nsupdate. NixOS twin of the ansible
# role ansible/roles/lan-dyndns (see docs/superpowers/specs/2026-12-04-lan-dyndns-design.md).
#
# The TSIG key is read at RUNTIME from `keyFile` (BIND key-block format, 0600).
# It must never be a Nix path / store path — the store is world-readable.
#
# Resolution of *.home.arpa is NOT configured here: on Tailscale machines,
# MagicDNS owns /etc/resolv.conf, so use a tailnet split-DNS route
# (home.arpa -> 192.168.1.20) in the Tailscale admin console instead.
{ config, lib, pkgs, ... }:

let
  cfg  = config.services.lanDyndns;
  fqdn = "${cfg.name}.${cfg.zone}";

  update = pkgs.writeShellScript "lan-dyndns-update" ''
    set -eu
    PATH=${lib.makeBinPath [ pkgs.iproute2 pkgs.dnsutils pkgs.gnused pkgs.gnugrep pkgs.coreutils pkgs.util-linux ]}

    log() { logger -t lan-dyndns "$*"; echo "$*"; }

    # Source address the kernel would use to reach the DNS server = our LAN IP.
    IP=$(ip -4 route get ${cfg.server} 2>/dev/null | sed -n 's/.* src \([0-9.]*\).*/\1/p' | head -n1)
    if [ -z "$IP" ]; then log "no route to ${cfg.server}; skipping"; exit 0; fi

    # Never publish an address from some other network (laptops, VPN routes).
    if ! printf '%s\n' "$IP" | grep -qE '${cfg.lanPrefixRegex}'; then
      log "not on the home LAN ($IP); skipping"; exit 0
    fi

    CURRENT=$(dig +short +time=3 +tries=2 @${cfg.server} ${fqdn} A 2>/dev/null | head -n1 || true)
    if [ "$CURRENT" = "$IP" ] && [ "''${1:-}" != "--force" ]; then exit 0; fi

    printf 'server %s\nzone %s\nupdate delete %s A\nupdate add %s %s A %s\nsend\n' \
      ${cfg.server} ${cfg.zone} ${fqdn} ${fqdn} ${toString cfg.ttl} "$IP" \
      | nsupdate -k ${lib.escapeShellArg cfg.keyFile}
    log "registered ${fqdn} -> $IP (was: ''${CURRENT:-none})"
  '';
in
{
  options.services.lanDyndns = {
    enable = lib.mkEnableOption "self-registration of this host in the LAN DNS zone";

    name = lib.mkOption {
      type = lib.types.str;
      default = config.networking.hostName;
      defaultText = lib.literalExpression "config.networking.hostName";
      description = "Host label to register (the record is <name>.<zone>).";
    };
    zone = lib.mkOption {
      type = lib.types.str;
      default = "home.arpa";
      description = "DNS zone that accepts the signed updates.";
    };
    server = lib.mkOption {
      type = lib.types.str;
      default = "192.168.1.20";
      description = "Authoritative DNS server for the zone (the DiskStation).";
    };
    keyFile = lib.mkOption {
      type = lib.types.str;   # str, not path: must stay out of the Nix store
      default = "/etc/lan-dyndns.key";
      description = "Runtime path of the BIND-format TSIG key (0600). Never a store path.";
    };
    ttl = lib.mkOption {
      type = lib.types.int;
      default = 300;
      description = "TTL of the A record.";
    };
    interval = lib.mkOption {
      type = lib.types.str;
      default = "5min";
      description = "Re-registration interval (systemd time span).";
    };
    lanPrefixRegex = lib.mkOption {
      type = lib.types.str;
      default = "^192\\.168\\.1\\.";
      description = "Only register when the LAN IP matches this extended regex.";
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.services.lan-dyndns = {
      description = "Register ${fqdn} on ${cfg.server}";
      wants = [ "network-online.target" ];
      after = [ "network-online.target" ];
      # A fresh machine without the key still builds and boots; the unit just skips.
      unitConfig.ConditionPathExists = cfg.keyFile;
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${update}";
      };
    };

    systemd.timers.lan-dyndns = {
      description = "Periodic lan-dyndns re-registration";
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnBootSec = "30s";
        OnUnitActiveSec = cfg.interval;
      };
    };

    # Re-register as soon as DHCP hands out an address.
    networking.networkmanager.dispatcherScripts = lib.mkIf config.networking.networkmanager.enable [{
      type = "basic";
      source = pkgs.writeText "90-lan-dyndns" ''
        case "$2" in up|dhcp4-change) systemctl start --no-block lan-dyndns.service ;; esac
      '';
    }];
  };
}
