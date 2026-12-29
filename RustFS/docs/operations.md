# Operations

## Services and logs

```bash
ssh paulo@192.168.1.52
systemctl status rustfs
sudo journalctl -u rustfs -f
curl -s http://127.0.0.1:9000/health/ready
systemctl list-timers memory-alpha-backup.timer
```

If Nginx Proxy Manager or Pi-hole is down, reach the console through SSH, at http://localhost:9001/rustfs/console/:

```bash
ssh -L 9001:localhost:9001 paulo@192.168.1.52
```

Terraform can take the same way in. Open the tunnel, then in the project folder:

```bash
ssh -L 9000:localhost:9000 paulo@192.168.1.52
terraform init -reconfigure -backend-config='endpoints={s3="http://localhost:9000"}'
```

Run `terraform init -reconfigure` when the proxy is back.

## Backups

The VM archives the current states every day at 03:30 and keeps 30 days in `/var/backups/memory-alpha`. They are on the same disk as the VM, so bring a copy to this computer regularly, and always before an upgrade:

```bash
./scripts/pull-backup.sh            # to RustFS/backups, or give another folder
```

It makes a new backup first and also saves the state of `memory-alpha` itself. The files are encrypted with `setup/.vault_pass`, and the newest 30 are kept. To run it every day at 13:00, with `crontab -e` (the SSH key must work without a passphrase prompt):

```text
0 13 * * * $HOME/Projects/Infra/RustFS/scripts/pull-backup.sh
```

Open one:

```bash
cd setup
ansible-vault decrypt --output /tmp/states.tar.gz ../backups/terraform-state-DATE.tar.gz.vault
```

Delete the decrypted file afterwards: it holds secrets.

## Rebuild the VM

1. If `provisioning/terraform.tfstate` was lost, decrypt `backups/memory-alpha-DATE.tfstate.vault` to that path.
2. Run `ssh-keygen -R 192.168.1.52` and `./scripts/deploy.sh`. The vault is the same, so the credentials of every client still work.
3. Open the newest backup and send each state back, from its project folder:

   ```bash
   terraform init -reconfigure
   terraform state push /path/to/terraform-state/homelab/scriptorium/terraform.tfstate
   terraform plan
   ```

## Upgrade RustFS

1. Read the [release notes](https://github.com/rustfs/rustfs/releases), then run `./scripts/pull-backup.sh`.
2. Change `rustfs_version` and `rustfs_sha256` in `setup/group_vars/all/vars.yml`. The checksum is the one for `rustfs-linux-x86_64-gnu-vVERSION.deb` in the `SHA256SUMS` file of the release. The same goes for `rustfs_cli_*`.
3. `./scripts/deploy.sh --setup-only`
4. `./scripts/check-locking.sh`. If it fails, do not run Terraform until it is fixed.

## Change a secret

```bash
cd setup && ansible-vault edit group_vars/all/vault.yml    # new values: openssl rand -hex 24
cd .. && ./scripts/deploy.sh --setup-only
```

Then update the client: remove the `[memory-alpha]` section from `~/.aws/credentials` and run `configure-client.sh`, or change the variable group in Semaphore. After a failed login RustFS may refuse that user for up to a minute.
