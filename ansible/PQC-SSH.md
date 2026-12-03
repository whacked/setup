# Post-quantum SSH rollout

Playbook `pqc-ssh.yml` + role `roles/ssh-pqc`. Enter the env with `cd ~/setup/ansible && nix-shell`.
The shell provides OpenSSH 10.6 from nixpkgs-unstable; macOS `/usr/bin/ssh` cannot use ML-DSA keys.

## What "PQ-ready" means here

| Layer | Threat | Fix | Server needs |
|---|---|---|---|
| Key exchange | harvest-now-decrypt-later: recorded sessions decrypted later | hybrid PQ KEX only (`mlkem768x25519-sha256`, `sntrup761x25519-sha512`) | sntrup: OpenSSH ≥ 8.5, mlkem: ≥ 9.9 |
| User identity | future forgery of logins once a quantum computer exists | `ssh-mldsa44-ed25519` keys | OpenSSH ≥ 10.6 |

KEX is the urgent part and works on almost every current distro. PQ identities only work on 10.6+.
OpenSSH 10.4–10.5 had an experimental `ssh-mldsa44-ed25519@openssh.com` variant. 10.6 does not accept those keys, so do not create them.

## Phases (one host at a time: `-l host`)

| Tag | Changes | Safety |
|---|---|---|
| *(none)* / `audit` | nothing; appends a line to `pqc-status/status.jsonl` | read-only; runs first in every phase |
| `upgrade` | distro `openssh-server` → latest | `sshd -t`, then a fresh login on the main port |
| `apply` | adds the new key next to the old ones; drop-in `/etc/ssh/sshd_config.d/40-pqc.conf` (PQ-only KEX, accepts the ML-DSA key type) | 1) throwaway sshd on `pqc_alt_port` with the new settings, logged into first; 2) dead-man timer reverts in 300 s unless disarmed; 3) `sshd -t` and a check that the drop-in actually wins; 4) `reload`, not restart; 5) a fresh PQ-only login on the main port disarms the timer. Any failure rolls back immediately. |
| `revoke-old` | removes `pqc_revoke_pubkey_files` from `authorized_keys` | refuses unless the new key is usable, authorized and proven by a fresh login; proves it again afterwards |

Helpers: `pqc-ssh HOST USER PORT KEY [tags]` (one-off host), `pqc-run INVENTORY [tags] -l host`,
`pqc-status` (checklist table), `pqc-probe HOST [PORT]` (no-login KEX check), `pqc-keygen`.
Sudo with a password: add `-K`.

## One-time setup (you)

1. `nix-shell`, then `pqc-keygen` (writes `~/.ssh/id_mldsa44_ed25519`; set a passphrase).
2. Load it into an agent that understands ML-DSA. Your macOS agent probably does not, so inside the nix-shell:
   `eval $(ssh-agent) && ssh-add ~/.ssh/id_mldsa44_ed25519 <old keys...>`
3. Client-side KEX: your ssh config puts `ecdh-sha2-nistp256` first in `KexAlgorithms`, so this Mac
   negotiates classical ECDH wherever the server allows it. Remove that line, or start the list with
   `mlkem768x25519-sha256,sntrup761x25519-sha512,`.
4. `cp inventory/pqc.example.ini inventory/pqc.ini` and fill it in (gitignored).

## Per-server checklist

- [ ] `pqc-run inventory/pqc.ini audit -l HOST`: note verdict / next step
- [ ] keep a root shell open on the host for the whole procedure
- [ ] `NO_PQ_SUPPORT` → `upgrade`, re-audit; still none → discuss (OS upgrade or a parallel newer sshd)
- [ ] `apply`; watch the two `kex: algorithm: mlkem…/sntrup…` lines
- [ ] from a second terminal: `ssh -i ~/.ssh/id_mldsa44_ed25519 -o IdentitiesOnly=yes HOST` (10.6+ hosts)
- [ ] other things that log in to this host (CI, backups, other admins) can still negotiate PQ KEX?
      If not, use `-e pqc_allow_classical_kex=true` (PQ preferred) for now
- [ ] `revoke-old` (10.6+ hosts only) and switch `ansible_ssh_private_key_file` to the new key
- [ ] `pqc-status` shows `PQ_ONLY ... done`

## Not covered yet

- ML-DSA **host** keys (clients would need to re-learn host keys).
- Hosts without systemd, or with no `Include sshd_config.d` line: apply refuses; handle by hand.
- Servers whose distro has no PQ KEX at all (e.g. OpenSSH < 8.5): a parallel sshd build is not automated.
- `revoke-old` only touches `pqc_target_user`'s `~/.ssh/authorized_keys`.

Tested against throwaway Debian bookworm (9.2), trixie (10.0) and sid (10.6) containers:
audit/apply/revoke-old/upgrade, the forced-failure rescue rollback, and the timer rollback.
