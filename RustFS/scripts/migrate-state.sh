#!/usr/bin/env bash
# Move the local Terraform state of a project to the bucket on memory-alpha.
#   ./scripts/migrate-state.sh Scriptorium/provisioning
# Writes backend.tf in the project. If anything fails, the project goes back to its local state.
set -euo pipefail

REPO="${REPO_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
ENDPOINT="${S3_ENDPOINT:-https://s3.kode.expert}"
[[ -n "${AWS_ACCESS_KEY_ID:-}" ]] || export AWS_PROFILE="${AWS_PROFILE:-memory-alpha}"

log() { printf '\n==> %s\n' "$*"; }
die() { echo "ERROR: $*" >&2; exit 1; }

for cmd in terraform jq; do command -v "$cmd" >/dev/null || die "'$cmd' is not installed."; done
[[ $# == 1 ]] || die "usage: $0 PROJECT_FOLDER (relative to the repository, e.g. Scriptorium/provisioning)"
project="${1%/}"
dir="$REPO/$project"
[[ -f "$dir/versions.tf" ]] || die "$dir is not a Terraform project."
[[ "$project" != RustFS/* ]] || die "the state of memory-alpha stays local: it is needed to rebuild memory-alpha."
[[ ! -e "$dir/backend.tf" ]] || die "$project already has a backend.tf."

state="$dir/terraform.tfstate"
if [[ ! -s "$state" ]] || [[ "$(jq '.resources | length' "$state")" == 0 ]]; then
  die "$state has no resources. If the project runs somewhere else (Semaphore, another computer), its state is there. See docs/terraform-state.md."
fi

# Scriptorium/provisioning -> homelab/scriptorium/terraform.tfstate
name="${project%/provisioning}"
key="homelab/${name,,}/terraform.tfstate"

umask 077
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

cat > "$work/backend.tf" <<HCL
# State on memory-alpha (see RustFS/docs/terraform-state.md). Credentials come from the
# environment: AWS_PROFILE=memory-alpha, or AWS_ACCESS_KEY_ID and AWS_SECRET_ACCESS_KEY.
terraform {
  required_version = ">= 1.11" # use_lockfile

  backend "s3" {
    bucket       = "terraform-state"
    key          = "$key"
    region       = "us-east-1"
    endpoints    = { s3 = "$ENDPOINT" }
    use_lockfile = true

    # Not AWS: skip what only exists there
    use_path_style              = true
    skip_credentials_validation = true
    skip_requesting_account_id  = true
    skip_metadata_api_check     = true
    skip_region_validation      = true
  }
}
HCL

log "Checking that $key is free"
mkdir "$work/probe"
cp "$work/backend.tf" "$work/probe/"
terraform -chdir="$work/probe" init -input=false >/dev/null || die "cannot open the bucket at $ENDPOINT."
# With nothing stored, "state pull" may still print an empty state, which has no lineage
remote="$(terraform -chdir="$work/probe" state pull | jq -r '.lineage // empty')"
[[ -z "$remote" ]] || die "there is already a state at $key. Refusing to overwrite it."

# What a plan would do, without the values
plan_actions() {
  terraform -chdir="$dir" plan -input=false -out="$work/plan" >/dev/null
  terraform -chdir="$dir" show -json "$work/plan" | jq -S '[.resource_changes[]? | {address, actions: .change.actions}] | sort_by(.address)'
}

log "Planning with the local state"
terraform -chdir="$dir" init -input=false >/dev/null
plan_actions > "$work/plan-before"
terraform -chdir="$dir" state pull | jq -S '{resources, outputs}' > "$work/state-before"

backup="$state.pre-s3-$(date +%Y%m%d-%H%M%S)"
cp "$state" "$backup"
echo "Copy of the local state: $backup"

rollback() {
  echo "ERROR: migration failed. Going back to the local state." >&2
  rm -f "$dir/backend.tf" "$dir/.terraform/terraform.tfstate"
  cp "$backup" "$state"
  terraform -chdir="$dir" init -input=false >/dev/null || true
  echo "The project uses its local state again. A copy may remain in the bucket at $key: delete it before the next try." >&2
}
trap 'rollback; rm -rf "$work"' EXIT

log "Migrating to $key"
install -m 644 "$work/backend.tf" "$dir/backend.tf"
terraform -chdir="$dir" init -migrate-state -force-copy -input=false >/dev/null

log "Comparing"
terraform -chdir="$dir" state pull | jq -S '{resources, outputs}' > "$work/state-after"
cmp "$work/state-before" "$work/state-after"
plan_actions > "$work/plan-after"
diff "$work/plan-before" "$work/plan-after"

trap 'rm -rf "$work"' EXIT
log "Done: same resources and same plan as before."
echo "Commit $project/backend.tf. Once you trust the new state, delete the local copies (they hold secrets):"
echo "  rm $state $state.backup $backup"
