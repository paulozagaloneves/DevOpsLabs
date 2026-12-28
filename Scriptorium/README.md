# Scriptorium

Dedicated VM on the Proxmox node `reliant` running [Scriptorium](https://scriptorium.kode.expert): the interactive Linux, Docker, Ansible and Proxmox courses, with accounts and progress in PostgreSQL. It is published through the existing Cloudflare Tunnel.

- `provisioning/`: Terraform creates the VM (Debian 13 genericcloud, cloud-init).
- `setup/`: Ansible roles for the base system, firewall, Docker, the application and the backups.
- `scripts/`: `gen-vault.sh` creates the secrets; `deploy.sh` runs everything.
- `docs/`: tunnel and day-to-day operations.

The application lives in `~/projetos/homelab` (`scriptorium/` and the four `*-labs/` folders). Ansible copies it to the VM and builds the images there.

| VM | ID | IP | Size |
|---|---|---|---|
| scriptorium | 151 | 192.168.1.51 | 2 vCPU, 4 GB, 40 GB |

## Install

You need Terraform, Ansible, `openssl` and `rsync` on this computer, and the SSH key loaded in the agent (`ssh-add ~/.ssh/id_ed25519`).

1. Create `provisioning/terraform.tfvars` from the example. The API token is the same one SemaphoreUI uses.

   ```bash
   cp provisioning/terraform.tfvars.example provisioning/terraform.tfvars
   ```

2. The vault was already generated. Keep a copy of `setup/.vault_pass` somewhere safe. On a new computer without the vault, run `./scripts/gen-vault.sh`.

3. Create the VM and install everything. Terraform shows the plan and asks before applying it.

   ```bash
   ./scripts/deploy.sh
   ```

4. Create the first teacher account. The command prints a link that works once, for 24 hours.

   ```bash
   ssh paulo@192.168.1.51 sudo scriptorium-teacher
   ```

5. Rehearse before opening it to the Internet. The firewall only lets the tunnel in, so go through SSH and open the "Rehearsal over SSH" link:

   ```bash
   ssh -L 8080:localhost:8080 paulo@192.168.1.51
   ```

6. Publish it: [docs/cloudflare-tunnel.md](docs/cloudflare-tunnel.md).

## Security

- Only 192.168.1.30 (cloudflared) reaches port 8080. SSH is open to 192.168.1.0/24, with keys only.
- The VM and its containers cannot start connections to the LAN, except DNS to 192.168.1.53. If the DNS server changes, update `scriptorium_dns_servers`.
- IPv6 is off on the VM.
- Security updates are automatic, with a reboot at 04:30 when needed.
- The database is on an internal Docker network, with no published port.

Everything configurable is in `setup/group_vars/all/vars.yml`. Secrets (`terraform.tfvars`, the Terraform state and `.vault_pass`) are ignored by Git.
