# RustFS (`memory-alpha`)

Dedicated VM on the Proxmox node `reliant` running [RustFS](https://rustfs.com), an S3-compatible object store. It holds the Terraform state of the homelab projects.

| Item | Value |
|---|---|
| VM | `memory-alpha` (ID 152), Debian 13, 2 vCPU, 2 GB RAM, 20 GB disk |
| IP | `192.168.1.52` |
| S3 API | https://s3.kode.expert (Nginx Proxy Manager → port 9000) |
| Web console | https://s3-console.kode.expert/rustfs/console/ (Nginx Proxy Manager → port 9001) |
| Bucket | `terraform-state`, versioned |

- `provisioning/`: Terraform creates the VM.
- `setup/`: Ansible roles for the base system, firewall, RustFS, the state bucket and the backups.
- `scripts/`: installation, client setup, lock check, backup and state migration.
- `docs/`: [Pi-hole](docs/pihole.md), [Nginx Proxy Manager](docs/nginx-proxy-manager.md), [Terraform state](docs/terraform-state.md), [operations](docs/operations.md).

## Install

You need Terraform >= 1.11, Ansible, `openssl`, `curl` and `jq` on this computer, and the SSH key loaded in the agent (`ssh-add ~/.ssh/id_ed25519`). Check in Proxmox that VM ID 152 and 192.168.1.52 are free.

1. Create `provisioning/terraform.tfvars` from the example. The API token is the same one SemaphoreUI uses.

   ```bash
   cp provisioning/terraform.tfvars.example provisioning/terraform.tfvars
   ```

2. Generate the secrets. Keep a copy of `setup/.vault_pass` outside this computer: the backups cannot be opened without it.

   ```bash
   ./scripts/gen-vault.sh
   ```

3. Create the VM and install everything. Terraform shows the plan and asks before applying it.

   ```bash
   ./scripts/deploy.sh
   ```

4. Add the DNS records ([docs/pihole.md](docs/pihole.md)) and the proxy hosts ([docs/nginx-proxy-manager.md](docs/nginx-proxy-manager.md)).

5. Give Terraform on this computer access to the bucket, then check that state locking works through the proxy:

   ```bash
   ./scripts/configure-client.sh
   ./scripts/check-locking.sh
   ```

6. Move the projects, one at a time: [docs/terraform-state.md](docs/terraform-state.md).

## Security

- Ports 9000 and 9001 only accept Nginx Proxy Manager (192.168.1.200). SSH is open to 192.168.1.0/24, with keys only.
- HTTPS ends at Nginx Proxy Manager. Between it and the VM the traffic is plain HTTP on the LAN.
- Terraform state holds secrets in plain text. Do not publish either name through Cloudflare Tunnel.
- `terraform` (this computer) and `semaphore` can read and write the state bucket and nothing else. They cannot see old versions. `admin` is only for the console and Ansible.
- There is one disk, so RustFS adds no redundancy. Versions protect against mistakes; the [backups](docs/operations.md#backups) protect against losing the VM.
