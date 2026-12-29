#!/usr/bin/env bash
# Back up the Terraform states now and copy them to this computer, encrypted with the vault password.
# Also saves this project's own state, which is not in the bucket.
#   ./scripts/pull-backup.sh [FOLDER]    (default: RustFS/backups)
# Open one with (from setup/): ansible-vault decrypt --output FILE.tar.gz ../backups/FILE.tar.gz.vault
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VM="paulo@192.168.1.52"
DEST="$(realpath -m "${1:-$ROOT/backups}")"
LOCAL_STATE="$ROOT/provisioning/terraform.tfstate"
KEEP=30

umask 077
mkdir -p "$DEST"
stamp="$(date +%Y%m%d-%H%M%S)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

# Encrypted before it reaches its final name, so an interrupted copy never looks like a good one
save() {
  (cd "$ROOT/setup" && ansible-vault encrypt --output "$work/out" "$1")
  mv "$work/out" "$DEST/$2"
  echo "Saved: $DEST/$2"
}

remote="$(ssh "$VM" sudo memory-alpha-backup)"
ssh "$VM" sudo cat "$remote" > "$work/states.tar.gz"
tar -tzf "$work/states.tar.gz" > /dev/null
save "$work/states.tar.gz" "terraform-state-$stamp.tar.gz.vault"

if [[ -s "$LOCAL_STATE" ]]; then
  cp "$LOCAL_STATE" "$work/memory-alpha.tfstate"
  save "$work/memory-alpha.tfstate" "memory-alpha-$stamp.tfstate.vault"
fi

# Keep the newest copies of each kind
for kind in terraform-state memory-alpha; do
  find "$DEST" -maxdepth 1 -name "$kind-*.vault" | sort -r | tail -n "+$((KEEP + 1))" | xargs -r -d '\n' rm -f
done
