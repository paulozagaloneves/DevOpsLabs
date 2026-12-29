#!/usr/bin/env bash
# Provision the VM with Terraform and configure it with Ansible.
#   ./scripts/deploy.sh              -> provisioning + setup
#   ./scripts/deploy.sh --setup-only -> Ansible only (also used to publish new labs)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VM_IP="192.168.1.51"
VM_USER="paulo"
SETUP_ONLY=false
[[ "${1:-}" == "--setup-only" ]] && SETUP_ONLY=true

log() { printf '\n==> %s\n' "$*"; }
die() { echo "ERROR: $*" >&2; exit 1; }

command -v rsync >/dev/null || die "'rsync' is not installed."
[[ -f "$ROOT/setup/group_vars/all/vault.yml" ]] || die "vault not found. Run ./scripts/gen-vault.sh first."

if ! $SETUP_ONLY; then
  [[ -f "$ROOT/provisioning/terraform.tfvars" ]] || die "provisioning/terraform.tfvars not found (see terraform.tfvars.example)."

  log "Provisioning VM with Terraform"
  cd "$ROOT/provisioning"
  # Credentials for the state bucket on memory-alpha, unless they are already in the environment
  [[ -n "${AWS_ACCESS_KEY_ID:-}" ]] || export AWS_PROFILE="${AWS_PROFILE:-memory-alpha}"
  terraform init -input=false
  terraform plan -input=false -out=tfplan
  read -r -p "Apply this plan? [y/N] " answer
  [[ "$answer" =~ ^[Yy]$ ]] || { rm -f tfplan; echo "Aborted."; exit 1; }
  terraform apply -input=false tfplan
  rm -f tfplan
fi

log "Waiting for SSH on $VM_IP"
ssh_ready=false
for _ in $(seq 1 60); do
  if ssh -o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=accept-new "$VM_USER@$VM_IP" true 2>/dev/null; then
    ssh_ready=true
    break
  fi
  sleep 5
done
if ! $ssh_ready; then
  echo "       If the VM was rebuilt, remove its old host key: ssh-keygen -R $VM_IP" >&2
  echo "       Then resume with: ./scripts/deploy.sh --setup-only" >&2
  die "could not log in to $VM_USER@$VM_IP over SSH."
fi

log "Configuring Scriptorium with Ansible"
cd "$ROOT/setup"
ansible-galaxy collection install -r requirements.yml
ansible-playbook site.yml

log "Done. Next steps are in README.md: first teacher account, rehearsal, tunnel."
