#!/usr/bin/env bash
# Add the "memory-alpha" profile to ~/.aws/credentials, which Terraform reads to reach the state bucket.
set -euo pipefail

SETUP="$(cd "$(dirname "${BASH_SOURCE[0]}")/../setup" && pwd)"
PROFILE="memory-alpha"
FILE="${AWS_SHARED_CREDENTIALS_FILE:-$HOME/.aws/credentials}"

if [[ -f "$FILE" ]] && grep -qxF "[$PROFILE]" "$FILE"; then
  echo "ERROR: profile [$PROFILE] already exists in $FILE. Remove it first to write it again." >&2
  exit 1
fi

secret="$(cd "$SETUP" && ansible-vault view group_vars/all/vault.yml | sed -n 's/^vault_rustfs_terraform_secret: "\(.*\)"$/\1/p')"
[[ -n "$secret" ]] || { echo "ERROR: vault_rustfs_terraform_secret not found in the vault." >&2; exit 1; }

umask 077
mkdir -p "$(dirname "$FILE")"
printf '\n[%s]\naws_access_key_id = terraform\naws_secret_access_key = %s\n' "$PROFILE" "$secret" >> "$FILE"
echo "Profile [$PROFILE] added to $FILE"
