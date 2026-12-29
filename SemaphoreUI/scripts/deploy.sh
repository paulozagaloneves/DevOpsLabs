#!/usr/bin/env bash
# Provision the VM with Terraform and configure it with Ansible.
#   ./scripts/deploy.sh             -> provisioning + setup
#   ./scripts/deploy.sh --setup-only -> Ansible only
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VM_IP="192.168.1.40"
VM_USER="paulo"
SETUP_ONLY=false
[[ "${1:-}" == "--setup-only" ]] && SETUP_ONLY=true

log() { printf '\n==> %s\n' "$*"; }

if [[ ! -f "$ROOT/setup/group_vars/all/vault.yml" ]]; then
  echo "ERROR: vault not found. Run ./scripts/gen-vault.sh first." >&2
  exit 1
fi

if ! $SETUP_ONLY; then
  if [[ ! -f "$ROOT/provisioning/terraform.tfvars" ]]; then
    echo "ERROR: provisioning/terraform.tfvars not found (see terraform.tfvars.example)." >&2
    exit 1
  fi

  log "Provisioning VM with Terraform"
  cd "$ROOT/provisioning"
  # Credentials for the state bucket on memory-alpha, unless they are already in the environment
  [[ -n "${AWS_ACCESS_KEY_ID:-}" ]] || export AWS_PROFILE="${AWS_PROFILE:-memory-alpha}"
  terraform init -input=false
  terraform plan -input=false -out=tfplan
  read -r -p "Apply this plan? [y/N] " answer
  [[ "$answer" =~ ^[Yy]$ ]] || { echo "Aborted."; exit 1; }
  terraform apply -input=false tfplan
  rm -f tfplan
fi

log "Waiting for SSH on $VM_IP"
ssh_ready=false
for _ in $(seq 1 60); do
  if ssh -o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=accept-new \
       "$VM_USER@$VM_IP" true 2>/dev/null; then
    ssh_ready=true
    break
  fi
  sleep 5
done
if ! $ssh_ready; then
  echo "ERROR: could not log in to $VM_USER@$VM_IP over SSH." >&2
  echo "       If the VM was rebuilt, remove its old host key: ssh-keygen -R $VM_IP" >&2
  echo "       Then resume with: ./scripts/deploy.sh --setup-only" >&2
  exit 1
fi

log "Waiting for cloud-init to finish"
ssh -o BatchMode=yes "$VM_USER@$VM_IP" 'cloud-init status --wait' || true

log "Configuring Semaphore UI with Ansible"
cd "$ROOT/setup"
ansible-galaxy collection install -r requirements.yml
ansible-playbook site.yml

log "Done. Semaphore UI: https://semaphoreui.kode.expert (after the Pi-hole and NPM steps in docs/)"
