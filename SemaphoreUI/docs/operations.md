# Operations

All commands run on the VM (`ssh paulo@192.168.1.40`) unless stated otherwise.

## Services and logs

```bash
systemctl status semaphore postgresql
journalctl -u semaphore -f
curl -s http://127.0.0.1:3000/api/ping      # pong
```

| Path | Contents |
|---|---|
| `/etc/semaphore/config.json` | Configuration (managed by Ansible; do not edit by hand) |
| `/var/lib/semaphore/tmp` | Repository checkouts and task working dirs |
| `/etc/systemd/system/semaphore.service` | systemd unit |
| `/etc/nftables.conf` | Firewall rules |

## Backup

The database holds everything: projects, keys (encrypted with `access_key_encryption`), templates and task history.

```bash
sudo -u postgres pg_dump -Fc semaphore > semaphore-$(date +%F).dump
```

Also keep `setup/.vault_pass` and `setup/group_vars/all/vault.yml` safe. Without `access_key_encryption`, the stored keys in a restored database cannot be decrypted.

### Restore

```bash
sudo systemctl stop semaphore
sudo -u postgres dropdb semaphore
sudo -u postgres createdb -O semaphore semaphore
sudo -u postgres pg_restore -d semaphore --role=semaphore semaphore-YYYY-MM-DD.dump
sudo systemctl start semaphore
```

## Upgrade Semaphore

1. Set `semaphore_version` in `setup/group_vars/all/vars.yml` to the new release (see https://github.com/semaphoreui/semaphore/releases). Leaving it empty uses the latest release.
2. Take a backup (above).
3. From your workstation: `./scripts/deploy.sh --setup-only`.

The playbook installs the new `.deb` only when the version changes, runs the migrations and restarts the service.

## Upgrade the tools

1. Set the new `toolchain_*_version` values in `setup/group_vars/all/vars.yml`. An empty value installs the latest release.
2. Make sure no task is running: Semaphore restarts when Terraform, OpenTofu or Terragrunt changes.
3. From your workstation: `./scripts/deploy.sh --setup-only`.

To roll back, set the previous version and run it again.

- `ansible-vault` has no version of its own; it comes with Ansible.
- Python packages your playbooks need on the controller go in `toolchain_ansible_extra_packages` (for example `[proxmoxer, requests]`).
- Terragrunt runs OpenTofu by default. To use Terraform, set `TG_TF_PATH=terraform` in the Semaphore environment (variable group).

## Local user management

Via the UI: **Users** (as admin). Via the CLI:

```bash
SEM="sudo -u semaphore semaphore --config /etc/semaphore/config.json"

$SEM users list
$SEM users add --login jdoe --name "John Doe" --email jdoe@kode.expert --password 'S3cret!'
$SEM users add --admin --login ops --name "Ops" --email ops@kode.expert --password 'S3cret!'
$SEM users change-by-login --login jdoe --password 'NewS3cret!'
$SEM users delete --login jdoe
```

Changing `vault_semaphore_admin_password` in the vault does **not** change an existing admin's password. The playbook only creates the admin when it does not exist yet. Use `change-by-login` instead.

## Secrets

```bash
cd setup
ansible-vault view group_vars/all/vault.yml
ansible-vault edit group_vars/all/vault.yml
```

Do not rotate `access_key_encryption` after keys have been stored. Existing keys would no longer decrypt.

## Rebuild the VM

```bash
cd provisioning && terraform destroy && terraform apply
ssh-keygen -R 192.168.1.40   # the new VM has a new host key
cd .. && ./scripts/deploy.sh --setup-only
```

Restore the database backup afterwards if you need the previous data.
