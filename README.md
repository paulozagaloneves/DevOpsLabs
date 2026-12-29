# DevOpsLabs

DevOps testing labs for a homelab running on Proxmox VE. Each directory is a
self-contained project used to try out tools and practices (Infrastructure as
Code, configuration management, observability) before relying on them for
anything serious.

## Projects

| Project | Stack | Description |
|---|---|---|
| [`DevOpsLabs/proxmox-vms`](DevOpsLabs/proxmox-vms/README.md) | Terraform (bpg/proxmox), cloud-init | Provisions test VMs (Debian 13, Debian 14, Fedora 45) on the Proxmox node `defiant`. |
| [`SemaphoreUI`](SemaphoreUI/README.md) | Terraform, Ansible, PostgreSQL | Dedicated VM on the Proxmox node `reliant` running Semaphore UI with a local PostgreSQL database, behind Nginx Proxy Manager. |
| [`Scriptorium`](Scriptorium/README.md) | Terraform, Ansible, Docker, PostgreSQL | Dedicated VM on the Proxmox node `reliant` running the Scriptorium interactive courses, published through Cloudflare Tunnel. |
| [`RustFS`](RustFS/README.md) | Terraform, Ansible, RustFS | Dedicated VM `memory-alpha` on the Proxmox node `reliant` with S3 storage for the Terraform state, behind Nginx Proxy Manager. |
| [`Temperature`](Temperature/) | Grafana | Grafana dashboards for monitoring the server temperatures. |

### DevOpsLabs/proxmox-vms

Terraform project that downloads cloud images and creates general-purpose test
VMs on Proxmox with cloud-init (user, SSH key, `qemu-guest-agent`, package
updates).

| VM | ID | IP |
|---|---|---|
| debian-13-devops | 100 | 192.168.1.210 |
| debian-14-devops | 101 | 192.168.1.211 |
| fedora-45-devops | 102 | 192.168.1.212 |

### SemaphoreUI

End-to-end deployment of [Semaphore UI](https://semaphoreui.com/):

- `provisioning/` – Terraform creates the VM (Debian 13, cloud-init).
- `setup/` – Ansible roles for PostgreSQL and Semaphore (systemd service, nftables firewall).
- `scripts/` – `gen-vault.sh` generates the Ansible Vault secrets; `deploy.sh` runs everything.
- `docs/` – Pi-hole DNS, Nginx Proxy Manager and day-2 operations guides.

### Temperature

Grafana dashboard exports (JSON) with the server temperature panels. Import
them in Grafana through *Dashboards → New → Import*.

## Common prerequisites

- Proxmox VE node with an API token for Terraform
  (for example `pveum user token add terraform@pve provider --privsep 0`).
- Terraform >= 1.11, Ansible (core >= 2.15) and `openssl` on the workstation.
- SSH key loaded in the agent (`ssh-add ~/.ssh/id_ed25519`).

## Secrets

Credentials are never committed:

- `terraform.tfvars` is ignored; copy `terraform.tfvars.example` and fill it in.
- Terraform state and plans (`*.tfstate`, `tfplan`) are ignored, as they contain secrets in plain text.
- Terraform state moves to the S3 bucket on `memory-alpha`, one project at a time: see [`RustFS/docs/terraform-state.md`](RustFS/docs/terraform-state.md).
- Ansible secrets live in an encrypted `vault.yml`; the vault password file (`.vault_pass`) is ignored.
