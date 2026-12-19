#!/usr/bin/env bash
# Generate the Ansible Vault with all Semaphore secrets and encrypt it.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SETUP="$ROOT/setup"
VAULT="$SETUP/group_vars/all/vault.yml"
PASS_FILE="$SETUP/.vault_pass"

for cmd in openssl ansible-vault; do
  command -v "$cmd" >/dev/null || { echo "ERROR: '$cmd' is not installed." >&2; exit 1; }
done

if [[ -e "$VAULT" ]]; then
  echo "ERROR: $VAULT already exists. Refusing to overwrite it." >&2
  echo "       Edit it with: cd setup && ansible-vault edit group_vars/all/vault.yml" >&2
  exit 1
fi

if [[ ! -s "$PASS_FILE" ]]; then
  echo "Creating vault password file $PASS_FILE"
  umask 077
  openssl rand -base64 32 > "$PASS_FILE"
fi

key()      { openssl rand -base64 32; }
password() { openssl rand -base64 48 | tr -dc 'A-Za-z0-9' | head -c 24; }

ADMIN_PASSWORD="$(password)"

umask 077
cat > "$VAULT" <<YAML
---
vault_semaphore_db_password: "$(password)"
vault_semaphore_admin_password: "${ADMIN_PASSWORD}"
vault_semaphore_cookie_hash: "$(key)"
vault_semaphore_cookie_encryption: "$(key)"
vault_semaphore_access_key_encryption: "$(key)"
YAML

ansible-vault encrypt --vault-password-file "$PASS_FILE" "$VAULT" >/dev/null

echo "Vault created and encrypted: $VAULT"
echo "Vault password file:         $PASS_FILE (keep a backup somewhere safe)"
echo
echo "Semaphore admin password: ${ADMIN_PASSWORD}"
echo "(view it again later with: cd setup && ansible-vault view group_vars/all/vault.yml)"
