# NixOS Configuration Design

**Date:** 2026-03-19
**Author:** Claude Code
**Status:** Design Review

## Overview

Extend the existing home-manager-based nix setup (in `./nix`) to support NixOS machines. Create a declarative, reproducible system configuration that can be version-controlled and deployed to fresh NixOS instances.

## Problem Statement

Currently, `./nix/` contains a modular home-manager package configuration. This works well for macOS and Ubuntu, but lacks a NixOS system-level configuration. New NixOS machines require manual setup before home-manager can run.

## Solution Architecture

### Two-File System

**File 1: `./nix/nixos/configuration.nix`** (version-controlled, machine-agnostic)
- NixOS system configuration
- Imports user-specific settings from `/etc/nix/user-config.nix`
- Configures system services: SSH, docker, tailscale, wireguard
- Creates user account from external config
- Installs system-level packages (util.nix + conditional modules)
- Bootstraps home-manager integration

**File 2: `/etc/nix/user-config.nix`** (not version-controlled, machine-specific)
- Machine-specific settings (username, timezone, git config, service flags)
- Package inclusion flags (dev, cloud, gui, desktop, etc.)
- Generated from `./nix/nixos/user-config.nix.example` template
- **Note:** Uses `/etc/nix/user-config.nix` to match existing home-manager pattern (see `/tmp/trash/home.nix` line 8)

### Configuration Structure

`/etc/nix/user-config.nix` schema (imported by both configuration.nix and home-manager):
```nix
{
  # User identity
  username = "natto";
  homeDirectory = "/home/natto";  # optional, defaults to /home/${username}

  # System locale
  locale = "zh_TW.UTF-8";
  timeZone = "Asia/Taipei";

  # Git configuration (used by both NixOS SSH setup and home-manager)
  git = {
    userName = "tutankalex";
    userEmail = "tutankalex@users.noreply.github.com";
  };

  # Service flags
  tailscaleEnabled = true;
  wireguardEnabled = false;

  # Package inclusion flags (conditional module loading)
  includePackages = {
    dev = true;
    cloud = true;
    gui = false;
    desktop = false;
    work = false;
    containerization = false;
    electron = false;
  };

  # Optional: unfree packages
  includeUnfree = false;
}
```

### Configuration.nix Responsibilities

**User account creation:**
- Creates system user from `userConfig.username`
- Sets home directory: uses `userConfig.homeDirectory` if present, otherwise defaults to `/home/${username}` (via Nix `if-then-else`)
- Adds user to groups: `wheel` (sudo), `docker`

**SSH bootstrap:**
- Enables SSH server with password login disabled
- Fetches SSH public keys from GitHub user via Nix's `builtins.fetchUrl()` at build time:
  - URL: `https://github.com/${git.userName}.keys`
  - Result stored in user's `~/.ssh/authorized_keys` via `services.openssh.authorizedKeysCommand` or direct file management
  - Runs on every `nixos-rebuild switch` (idempotent) to keep keys in sync
  - **Network requirement:** Must have network access during `nixos-rebuild switch` (reasonable for fresh machine setup)
  - **Safety:** User has physical console access to machine if SSH key fetch fails or takes too long

**Services:**
- **Docker:** Enabled, user in docker group (sudo-less container management)
- **Tailscale:** Enable/disable via `userConfig.tailscaleEnabled`, autostart on boot if enabled
- **WireGuard:** Disabled block, enable/disable via `userConfig.wireguardEnabled`
- **Networking:** DHCP by default (standard NixOS behavior)

**System packages:**
- Base utilities from `./nix/util.nix` (always included)
- Conditional modules based on `includePackages` flags:
  - `dev` → dev.nix tools (Go, Python, Node, etc.)
  - `cloud` → cloud.nix tools (AWS CLI, etc.)
  - `gui` → GUI packages
  - `desktop` → desktop environment packages
  - Other modules as needed
- Unfree packages from `./nix/unfree.nix` if `includeUnfree = true`

**Locale & timezone:**
- Read from `userConfig.locale` and `userConfig.timeZone`
- Set system-wide

### Home-Manager Integration

Home-manager remains **standalone** (not integrated as NixOS module):
- Keeps home-manager config portable across heterogeneous machines (macOS/Ubuntu/NixOS)
- Home-manager imports `/etc/nix/user-config.nix` for user packages and git config
- **No changes to home.nix needed** — it already imports from `/etc/nix/user-config.nix` with fallback to local `./user-config.nix` (see `/tmp/trash/home.nix` lines 8-11)
- NixOS `configuration.nix` also imports from same path, ensuring consistency

### Deployment Workflow

1. **Write files locally in repo:**
   - `./nix/nixos/configuration.nix` (system config)
   - `./nix/nixos/user-config.nix.example` (template)

2. **Prepare machine:**
   - Fresh NixOS install with SSH access as root
   - Clone repo or copy files to machine

3. **Deploy & test:**
   ```bash
   # Copy files to machine (must have network access on remote)
   scp ./nix/nixos/configuration.nix natto@192.168.1.144:/tmp/
   scp ./nix/nixos/user-config.nix.example natto@192.168.1.144:/tmp/user-config.nix

   # On remote machine as root:
   sudo mkdir -p /etc/nix
   sudo cp /tmp/configuration.nix /etc/nixos/configuration.nix
   sudo cp /tmp/user-config.nix /etc/nix/user-config.nix
   sudo nixos-rebuild switch

   # SSH should work with GitHub keys (no password prompt)
   # Then as regular user:
   home-manager switch
   ```

4. **Verify & commit:**
   - Confirm both `nixos-rebuild switch` and `home-manager switch` succeed
   - Verify SSH works without password
   - Verify docker group membership
   - Commit files to repo

### Error Handling & Safety

**SSH key fetch failure:**
- User has physical access to machine (console login)
- Can fix configuration and retry
- Keys are fetched idempotently on every rebuild

**Package conflicts:**
- Keep base util.nix minimal; put heavyweight packages in conditional modules
- Flag unused modules as `false` in `includePackages`

**First-time bootstrap:**
- Root user needed for `nixos-rebuild switch`
- Regular user needed for `home-manager switch`
- Create user-config.nix before first rebuild

## Files to Create/Modify

| File | Type | Purpose |
|------|------|---------|
| `./nix/nixos/configuration.nix` | Create | Main NixOS system config |
| `./nix/nixos/user-config.nix.example` | Create | Template for /etc/nix/user-config.nix |
| `./nix/nixos/README.md` | Create | Setup instructions for operators |
| Home-manager `home.nix` | None | No changes — already imports from `/etc/nix/user-config.nix` |

## Testing Strategy

1. Deploy to 192.168.1.144 (fresh NixOS, Natto user)
2. Run `sudo nixos-rebuild switch` → verify system configuration
3. SSH as natto → verify keys work from GitHub
4. Run `home-manager switch` → verify user environment
5. Test docker: `docker ps` → verify user in docker group
6. Verify tailscale integration (if enabled)

## Success Criteria

- ✅ `nixos-rebuild switch` completes without errors
- ✅ SSH login works (no password prompt, GitHub keys)
- ✅ `home-manager switch` succeeds
- ✅ User can run docker without sudo
- ✅ Locale/timezone correct
- ✅ Files are version-controlled and reproducible
- ✅ Same config can be deployed to multiple machines with different user-config.nix
