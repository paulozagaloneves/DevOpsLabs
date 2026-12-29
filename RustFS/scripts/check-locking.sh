#!/usr/bin/env bash
# Check that the server refuses to create an object twice: Terraform's state lock depends on it.
# Run it after installing and after every RustFS upgrade.
set -euo pipefail

SETUP="$(cd "$(dirname "${BASH_SOURCE[0]}")/../setup" && pwd)"
ENDPOINT="${S3_ENDPOINT:-https://s3.kode.expert}"
URL="$ENDPOINT/terraform-state/lock-check-$(date +%s)-$$"

secret="$(cd "$SETUP" && ansible-vault view group_vars/all/vault.yml | sed -n 's/^vault_rustfs_terraform_secret: "\(.*\)"$/\1/p')"
[[ -n "$secret" ]] || { echo "ERROR: vault_rustfs_terraform_secret not found in the vault." >&2; exit 1; }

# The secret goes through a file descriptor, not the command line
s3() {
  curl -sS -o /dev/null -w '%{http_code}\n' --max-time 30 --aws-sigv4 aws:amz:us-east-1:s3 \
    -H 'x-amz-content-sha256: UNSIGNED-PAYLOAD' -K <(printf 'user = "terraform:%s"\n' "$secret") "$@"
}

trap 's3 -X DELETE "$URL" >/dev/null || true' EXIT

# Ten writers at once: exactly one may win
results="$(for i in $(seq 10); do s3 -X PUT -H 'If-None-Match: *' --data-binary "$i" "$URL" & done; wait)"
won="$(grep -c '^200$' <<<"$results" || true)"
refused="$(grep -c '^412$' <<<"$results" || true)"

if [[ "$won" == 1 && "$refused" == 9 ]]; then
  echo "OK: 1 writer got the lock, 9 were refused ($ENDPOINT)"
else
  echo "ERROR: expected one 200 and nine 412. Do not rely on state locking. Got:" >&2
  sort <<<"$results" | uniq -c >&2
  exit 1
fi
