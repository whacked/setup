# LAN dynamic DNS (`home.arpa`) — design

**Why.** The home router's DHCP reshuffles addresses on Pis and IoT devices. Anything
addressed by IP breaks — notably the MQTT broker (`192.168.1.138` hardcoded in role
defaults, now dead) and the ansible inventory. Router is not configurable; Tailscale
is not an option on the Pis; static IPs on every device are not trusted.

**Goal.** Everything is addressed by name. Exactly one host has a fixed address.

**Non-goals.** Replacing router DHCP. Naming non-Pi IoT devices (they only need to
reach the broker).

## Approaches considered
| | Approach | Verdict |
|---|---|---|
| A | mDNS only (`*.local`) | Fallback only — multicast is what flaky Wi-Fi drops; Docker/ESP support poor |
| **B** | **Self-registering DNS on the DiskStation (signed nsupdate)** | **Chosen** |
| C | MQTT retained-message registry | Doesn't solve "how do Pis find the broker" |
| D | Take over DHCP (dnsmasq/Pi-hole) | Needs router DHCP off — not possible |

## Design
- **Anchor:** DiskStation, fixed at `192.168.1.20` (outside router lease range
  `.101–.200`; note `.240–.249` is occupied by an extender-like MAC `28:11:a8:…`).
- **DNS:** DSM DNS Server (BIND), master zone `home.arpa`. Resolution service +
  forwarders ON (DSM refuses *all* queries, even authoritative, when it is off).
  Records: `ns`, `diskstation` → `.20`; `mqtt` CNAME → `diskstation`.
- **Updates:** "Limit zone update" → only TSIG key `lan-dyndns` (hmac-sha256).
  Unsigned updates verified REFUSED.
- **Pis:** ansible role `lan-dyndns` (applied in `site.yml` after
  `raspberry-pi-basic`, tag `lan-dyndns`):
  - `/usr/local/sbin/lan-dyndns-update` registers `<inventory_hostname>.home.arpa`
    → current IPv4 (TTL 300) only when changed;
  - triggered by NetworkManager dispatcher / dhcpcd hook + 5-min systemd timer;
  - resolver set to DiskStation first, router fallback (NM global-dns or
    `dhcpcd.conf static domain_name_servers`);
  - secret `lan_dyndns_tsig_secret` read by `group_vars/pi_hosts/lan-dyndns.yml`
    from the DSM-exported BIND key file at `~/.config/lan-dyndns/lan-dyndns.key`
    (0600, outside the repo).
- **Consumers:** broker host defaults → `mqtt.home.arpa`; inventory →
  `<host>.home.arpa` once registered. Mac: `/etc/resolver/home.arpa`
  (`nameserver 192.168.1.20`).

## Known gaps
- DiskStation down ⇒ no `home.arpa` names; broker is on the same box, so no new failure.
- `mqtt.home.arpa` CNAME was added dynamically (nsupdate); editing the zone in the DSM UI may drop it — re-add there if so. Pi A records self-heal within 5 min.
