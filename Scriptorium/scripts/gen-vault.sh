#!/usr/bin/env bash
# Generate the Ansible Vault with the Scriptorium database password.
set -euo pipefail

SETUP="$(cd "$(dirname "${BASH_SOURCE[0]}")/../setup" && pwd)"
VAULT="$SETUP/group_vars/all/vault.yml"
PASS_FILE="$SETUP/.vault_pass"

for cmd in openssl ansible-vault; do
  command -v "$cmd" >/dev/null || { echo "ERROR: '$cmd' is not installed." >&2; exit 1; }
done

if [[ -e "$VAULT" ]]; then
  echo "ERROR: $VAULT already exists. Refusing to overwrite it." >&2
  exit 1
fi

umask 077
[[ -s "$PASS_FILE" ]] || openssl rand -base64 32 > "$PASS_FILE"
# Encrypted straight from the pipe: the password never touches the disk in plain text.
printf -- '---\nvault_scriptorium_db_password: "%s"\n' "$(openssl rand -hex 24)" \
  | ansible-vault encrypt --vault-password-file "$PASS_FILE" --output "$VAULT"

echo "Vault created:       $VAULT"
echo "Vault password file: $PASS_FILE (keep a copy somewhere safe)"
