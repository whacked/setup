{ pkgs ? import <nixpkgs> {} }:
let
  # OpenSSH 10.6 (standard `ssh-mldsa44-ed25519` keys) is in unstable; stable's
  # 10.4 only makes the experimental @openssh.com variant that 10.6 rejects.
  unstable = import (builtins.fetchTarball
    "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.xz") {};
  # provides "echo-shortcuts"
  nix_shortcuts = import ../bash/nix_shortcuts.nix.sh { inherit pkgs; };
in pkgs.mkShell {
  buildInputs = [
    pkgs.ansible  # full ansible (ships ansible.posix / community.general)
    # OpenSSH >= 10.6 is required on the controller for ssh-mldsa44-ed25519 keys
    # (macOS /usr/bin/ssh is LibreSSL-based and lacks ML-DSA). It must shadow the
    # system ssh on PATH because ansible's ssh connection plugin calls `ssh`.
    unstable.openssh
    pkgs.jq
    pkgs.sshpass
  ] ++ nix_shortcuts.buildInputs;

  shellHook = nix_shortcuts.shellHook + ''
    export ANSIBLE_CONFIG="$PWD/ansible.cfg"
    export PQC_STATUS_FILE="''${PQC_STATUS_FILE:-$PWD/pqc-status/status.jsonl}"
    export PQC_KEX='mlkem768x25519-sha256,sntrup761x25519-sha512,sntrup761x25519-sha512@openssh.com'
    export PQC_KEYTYPE='ssh-mldsa44-ed25519'

    pqc-keygen() {  # <name>: create ~/.ssh/<name> as an ML-DSA-44+Ed25519 hybrid key (prompts for passphrase)
      local name="''${1:-id_mldsa44_ed25519}"
      ssh-keygen -t mldsa44-ed25519 -f "$HOME/.ssh/$name" -C "$(whoami)@$(hostname -s) pqc $(date +%F)"
    }

    pqc-probe() {  # <host> [port]: unauthenticated check of which KEX the server negotiates; PQ-only offer
      local host="$1" port="''${2:-22}"
      echo "--- default client offer:"
      ssh -F /dev/null -v -o BatchMode=yes -o ConnectTimeout=8 -o StrictHostKeyChecking=no \
          -o UserKnownHostsFile=/dev/null -p "$port" "probe@$host" true 2>&1 \
        | grep -E 'kex: algorithm:|Remote protocol version|no matching key exchange' | sed 's/^debug1: //'
      echo "--- PQ-only client offer:"
      ssh -F /dev/null -v -o BatchMode=yes -o ConnectTimeout=8 -o StrictHostKeyChecking=no \
          -o UserKnownHostsFile=/dev/null -o KexAlgorithms="$PQC_KEX" -p "$port" "probe@$host" true 2>&1 \
        | grep -E 'kex: algorithm:|no matching key exchange' | sed 's/^debug1: //'
    }

    pqc-ssh() {  # <host> <user> <port> <privkey> [tags=audit] [extra ansible args...]: run pqc-ssh.yml against one ad-hoc host
      if [ $# -lt 4 ]; then echo "usage: pqc-ssh HOST USER PORT PRIVKEY [TAGS] [-K] [-e k=v ...]"; return 1; fi
      local host="$1" user="$2" port="$3" key="$4" tags="''${5:-audit}"
      shift 4; [ $# -gt 0 ] && shift
      ansible-playbook -i "$host," pqc-ssh.yml --tags "$tags" \
        -e "ansible_user=$user ansible_port=$port ansible_ssh_private_key_file=$key" "$@"
    }

    pqc-run() {  # <inventory.ini> [tags=audit] [ansible args...]: run pqc-ssh.yml against an inventory (use -l to limit)
      local inv="$1" tags="''${2:-audit}"; shift; [ $# -gt 0 ] && shift
      ansible-playbook -i "$inv" pqc-ssh.yml --tags "$tags" "$@"
    }

    pqc-status() {  # show the latest audit result per host from the status jsonl (the checklist)
      [ -s "$PQC_STATUS_FILE" ] || { echo "no audits yet ($PQC_STATUS_FILE)"; return; }
      jq -s -r 'group_by(.host) | map(max_by(.ts)) | sort_by(.host)[]
        | [.host, .ts, .openssh, .verdict, (.next_step // "-")] | @tsv' "$PQC_STATUS_FILE" \
        | column -t -s $'\t'
    }

    echo-shortcuts ${__curPos.file}
    echo "ssh on PATH: $(command -v ssh) ($(ssh -V 2>&1))"
    ssh -Q key | grep -qx "$PQC_KEYTYPE" || echo "WARNING: this ssh cannot make/use $PQC_KEYTYPE keys"
  '';
}
