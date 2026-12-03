# Capability-driven, network-portable Raspberry Pi provisioning

**Date:** 2026-06-17
**Status:** Approved (design)
**Scope:** Refactor `./ansible` so diverse Pi versions, capabilities, and changing
network addresses are manageable.

## Problem

The current Ansible setup has three structural weaknesses that make it hard to
manage a fleet of mixed single-board computers:

1. **Changing IPs.** Hosts are addressed by hardcoded `ansible_host=192.168.1.x`
   in the INI inventory. The boards move between networks (home, lab, etc.) and
   get a different IP each time, forcing inventory edits that lose the previous
   network's mapping.
2. **Diverse board versions.** There is no abstraction for board model,
   architecture, or OS release. The fleet spans Pi Zero / Zero W (armv6), Zero W
   2 / Pi 3 (armv7/aarch64), Pi 4 (aarch64), and the Libre Computer Renegade
   (rk3228, armv7), running buster / bullseye / bookworm. Arch-specific `.deb`
   URLs are hardcoded to `arm64` in `raspberry-pi-extra`, which is wrong for
   32-bit boards.
3. **Capabilities.** Per-host capabilities use an inline INI array
   (`capabilities=["pimoroni"]`) that does not parse as a list — a comment in
   `hosts` notes "ok this doesn't work like an array?". The main playbook
   `raspberry-pi.yml` has degenerated into a graveyard of commented-out
   `include_role` blocks, and `pi4.yml` is a separate hardcoded duplicate.

## Key insight

**A board's address changes with the network, but what the board *is* and *has*
does not.** Those two concerns must live in different places:

- **Address layer** — swappable per network, holds only host → IP + group
  membership.
- **Identity layer** — stable, travels with the device: model and capabilities.

OS release and architecture are **auto-detected from Ansible facts**, never
declared, so a re-imaged board just works.

## Design

### 1. Directory layout

```
ansible/
  inventory/
    home.ini          # host -> IP for the "home" network + group membership
    lab.ini           # host -> IP for the "lab" network
    <network>.ini      # one file per network operated on
  host_vars/
    zero2_1.yml       # identity: model + capabilities (network-independent)
    pi4_1.yml
    rk3228_1.yml
  group_vars/
    all.yml           # capability_roles map + default capabilities: []
  site.yml            # single data-driven play (replaces raspberry-pi.yml + pi4.yml)
  roles/              # unchanged set, with arch/OS fixes in raspberry-pi-extra
  README.md           # run command + host_vars schema
```

### 2. Address layer — per-network inventories

Each `inventory/<network>.ini` contains only addresses and group membership. The
**same host names** recur across files with different IPs. All boards — Pis and
the Renegade — join a single play group `pi_hosts` so the play structure is
shared across every board type.

```ini
[pi_hosts]
zero2_1  ansible_host=192.168.1.142
pi4_1    ansible_host=192.168.1.50
rk3228_1 ansible_host=192.168.1.185

[pi_hosts:vars]
ansible_user=pi
ansible_python_interpreter=/usr/bin/python3
```

Run with `ansible-playbook -i inventory/home.ini site.yml`. Switching networks is
switching the `-i` file; nothing else changes. `host_vars/` lives at the playbook
root, so it is loaded regardless of which network inventory is selected.

> Note: the Renegade's default user may not be `pi`. Per-host overrides
> (`ansible_user`) go in that host's `host_vars` file or its inventory line.

### 3. Identity layer — `host_vars/<host>.yml`

Network-independent truth about each device:

```yaml
# host_vars/zero2_1.yml
model: pi-zero-2-w          # human metadata: pi-zero-w, pi-3, pi-4, renegade, ...
capabilities:
  - pimoroni-enviro
  - mics6814
```

`model` is documentation/metadata only. **Runtime decisions use facts**, not
`model`, so a board that is re-imaged or relabeled still provisions correctly.

### 4. Capability → role map (data-driven `site.yml`)

`group_vars/all.yml` owns the mapping and a safe default so hosts without a
`capabilities` key do not error:

```yaml
# group_vars/all.yml
capabilities: []            # default; real values come from host_vars
capability_roles:
  pimoroni-enviro: [pimoroni]
  mics6814:        [pimoroni-mics6814-python]
  seek-thermal:    [rpi-seek-thermal]
  co2meter:        [rpi-co2meter]
  pirate-audio:    [pimoroni-pirate-audio]
  onewire:         [onewire]
  rm-hull:         [rm-hull]
  plantgateway:    [plantgateway]
  temper:          [temper]
  home-assistant:  [python-miio, home-assistant]
  # one entry per capability; a capability may map to multiple ordered roles
```

`site.yml` applies a base role unconditionally, warns about any declared
capability that has no mapping, then loops the map to include each capability's
role(s):

```yaml
# site.yml
- hosts: pi_hosts
  become: true
  roles:
    - raspberry-pi-basic            # always applied
  tasks:
    - name: warn on unknown capabilities
      debug:
        msg: >-
          Unknown capabilities (no role mapping):
          {{ capabilities | difference(capability_roles.keys() | list) }}
      when: capabilities | difference(capability_roles.keys() | list) | length > 0

    - name: apply capability roles
      include_role: { name: "{{ item }}" }
      loop: >-
        {{ capability_roles.keys() | list
           | intersect(capabilities)
           | map('extract', capability_roles) | flatten | unique }}
```

The loop iterates over the **map's key order** (filtered to what the host
declares via `intersect`), not the host's list order. This makes role
application order deterministic and identical across hosts, independent of how
each `host_vars` file happens to order its capabilities. Unknown capabilities are
filtered out by `intersect`, so a typo warns (via the debug task) but does not
crash the run.

Adding a new sensor to an existing board = one line in its `host_vars`. Adding a
brand-new capability type = one line in `host_vars` plus one line in
`capability_roles`. The Pi 4 is simply a host whose `capabilities` list is
longer; `pi4.yml` is deleted.

### 5. OS / architecture differences — from facts, never declared

buster/bullseye/bookworm and armv6/armv7/aarch64 are read from
`ansible_distribution_release` and `ansible_architecture`:

- **`raspberry-pi-extra`**: the hardcoded `arm64` Veracrypt / Resilio `.deb` URLs
  become arch-selected via a lookup, so a 32-bit Zero gets the right package
  instead of a broken arm64 install:
  ```yaml
  deb_arch:
    armv6l:  armhf
    armv7l:  armhf
    aarch64: arm64
  # then reference: "{{ deb_arch[ansible_architecture] }}"
  ```
  If a mapped arch is missing for a board, the role should fail with a clear
  message rather than silently install the wrong package.
- **`raspberry-pi-basic`**: the Docker memory gate
  (`when: ansible_memtotal_mb >= 976`) stays as-is — it is already fact-driven and
  correctly excludes Zero-class boards.
- Roles that need release-specific package names gate on
  `ansible_distribution_release`.

### 6. Migration scope

- Convert the existing real hosts (`zero2_1`, the Pi 3(s) if active, `rk3228_1`
  Renegade, and the Pi 4) into `host_vars/<host>.yml` + one
  `inventory/<network>.ini` for the current network.
- Build `capability_roles` from the existing commented `when:` guards in
  `raspberry-pi.yml` — they already encode the capability → role mapping.
- Fix `raspberry-pi-extra` arch selection.
- Delete `raspberry-pi.yml` (graveyard) and `pi4.yml`.
- Add a real `ansible/README.md` documenting the run command and the `host_vars`
  schema.

## Out of scope (YAGNI)

- Tailscale / mDNS automatic addressing (per-network inventory files are the
  chosen mechanism).
- Secrets / Ansible Vault.
- Dynamic inventory and CI.
- Internals of the ~20 unrelated roles beyond the `raspberry-pi-extra` arch fix.

## Acceptance

- `ansible-playbook -i inventory/<network>.ini site.yml --list-hosts` resolves all
  boards from the chosen network file.
- A host's full identity (model + capabilities) is visible in exactly one file:
  its `host_vars/<host>.yml`.
- Adding a capability to a board requires editing only that board's `host_vars`
  (and `capability_roles` only if the capability is new).
- No board model has a separate playbook; `pi4.yml` and the commented-out
  `raspberry-pi.yml` are gone.
- `raspberry-pi-extra` installs the architecture-correct `.deb` on a 32-bit board.
```
