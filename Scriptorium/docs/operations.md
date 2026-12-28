# Operations

## Publish changes to the labs or the application

```bash
cd ~/projetos/homelab
python3 ferramentas/catalogo.py    # after adding labs or missions
python3 ferramentas/creditos.py    # after adding videos
cd ~/Projects/Infra/Scriptorium
./scripts/deploy.sh --setup-only
```

The site is down for a few seconds. Progress made meanwhile waits in each browser.

## Update nginx, Python and PostgreSQL

Debian and Docker update themselves. The container images do not. Once a month:

```bash
cd ~/Projects/Infra/Scriptorium/setup
ansible-playbook site.yml -e scriptorium_refresh_images=true
```

This stays on PostgreSQL 18. A new major version needs a dump and a restore.

## Backups

Every day at 03:30, kept for 14 days in `/var/backups/scriptorium`. They are on the same disk as the VM: if it fails, they go with it.

```bash
ssh paulo@192.168.1.51
sudo scriptorium-backup                                   # make one now
sudo ls -l /var/backups/scriptorium
sudo scriptorium-restore /var/backups/scriptorium/FILE    # asks first, and backs up the current data
```

Copy one to this computer:

```bash
ssh paulo@192.168.1.51 'sudo cat /var/backups/scriptorium/FILE' > FILE
```

## No teacher can log in

```bash
ssh paulo@192.168.1.51 sudo scriptorium-teacher
```

## Logs and state

```bash
ssh paulo@192.168.1.51
sudo -i
cd /opt/scriptorium/src/scriptorium
docker compose ps
docker compose logs --tail 100
systemctl list-timers scriptorium-backup.timer
```

## Database password

It is set when the database is created. Changing it in the vault later does not change it in PostgreSQL: run `ALTER ROLE scriptorium PASSWORD '...'` in `docker compose exec bd psql -U scriptorium` first.
