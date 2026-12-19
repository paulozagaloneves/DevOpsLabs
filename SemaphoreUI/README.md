# Semaphore UI

Semaphore UI with a local PostgreSQL database, running on a dedicated VM on the Proxmox node `defiant` (192.168.1.199).

| Item | Value |
|---|---|
| VM | `semaphoreui` (ID 140) |
| OS | Debian 13 (trixie) GenericCloud |
| Resources | 4 vCPU (`host`), 4 GB RAM (ballooning off), 50 GB disk |
| Disk | VirtIO SCSI single, `iothread=1`, `discard=on`, `ssd=1` |
| Network | VirtIO, `192.168.1.40/24`, GW `192.168.1.1`, DNS `192.168.1.53`, `1.1.1.1` |
| URL | https://semaphoreui.kode.expert (through Nginx Proxy Manager, 192.168.1.200) |
| Authentication | Local accounts |

## Layout

| Directory | Contents |
|---|---|
| `provisioning/` | Terraform (bpg/proxmox): cloud image, cloud-init snippet, VM |
| `setup/` | Ansible: `postgresql` and `semaphore` roles |
| `scripts/` | `gen-vault.sh` (secrets), `deploy.sh` (end-to-end run) |
| `docs/` | Pi-hole, Nginx Proxy Manager and operations guides |

## Prerequisites

On the Proxmox node, as root:

```bash
# API token: put the "value" in provisioning/terraform.tfvars
pveum user token add root@pam terraform --privsep 0

# Enable the "import" and "snippets" content types on the storage
pvesm set local-btrfs --content images,rootdir,iso,vztmpl,backup,snippets,import
```

On your workstation:

- Terraform >= 1.6 and Ansible (core >= 2.15), plus `openssl`.
- SSH to `root@192.168.1.199` with your key loaded in the agent (`ssh-add ~/.ssh/id_ed25519`). The provider uses it to upload the snippet.
- `~/.ssh/id_ed25519.pub`, which is injected into the VM for user `paulo`.

## Usage

```bash
# 1. Terraform variables
cp provisioning/terraform.tfvars.example provisioning/terraform.tfvars
$EDITOR provisioning/terraform.tfvars

# 2. Secrets (creates setup/.vault_pass and an encrypted setup/group_vars/all/vault.yml)
./scripts/gen-vault.sh

# 3. Provision and configure
./scripts/deploy.sh
```

To run each step by hand:

```bash
cd provisioning && terraform init && terraform plan && terraform apply
cd ../setup && ansible-galaxy collection install -r requirements.yml && ansible-playbook site.yml
```

To re-run only the configuration: `./scripts/deploy.sh --setup-only`.

## After deployment

1. Create the DNS record on Pi-hole: [docs/pihole.md](docs/pihole.md).
2. Create the proxy host on Nginx Proxy Manager: [docs/nginx-proxy-manager.md](docs/nginx-proxy-manager.md).
3. Log in at https://semaphoreui.kode.expert as `admin`. The password was printed by `gen-vault.sh`; you can also run `cd setup && ansible-vault view group_vars/all/vault.yml`.

Day-2 operations (backups, upgrades, users): [docs/operations.md](docs/operations.md).

## Notes

- The cloud image is downloaded under its own name (`semaphoreui-debian-13-genericcloud-amd64.qcow2`) so this state never touches the image managed by `DevOpsLabs/proxmox-vms`.
- SSH password login is disabled in cloud-init; access is by key only. The console password (`vm_password`) still works on the serial console.
- The VM firewall (nftables) only accepts port 3000 from the NPM host (192.168.1.200) and SSH from 192.168.1.0/24. Set `semaphore_firewall_enabled: false` to disable it.
