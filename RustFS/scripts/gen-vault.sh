#!/usr/bin/env bash
# Generate the Ansible Vault with the RustFS secrets.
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
# Encrypted straight from the pipe: the secrets never touch the disk in plain text.
{
  echo "---"
  for name in root_password terraform_secret semaphore_secret; do
    printf 'vault_rustfs_%s: "%s"\n' "$name" "$(openssl rand -hex 24)"
  done
} | (cd "$SETUP" && ansible-vault encrypt --output "$VAULT")   # ansible.cfg names the password file

echo "Vault created:       $VAULT"
echo "Vault password file: $PASS_FILE (keep a copy somewhere safe)"
echo "See the secrets with: cd setup && ansible-vault view group_vars/all/vault.yml"
