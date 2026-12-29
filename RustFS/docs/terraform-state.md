# Terraform state

## Layout

One bucket, one state per project. The key follows the folder in this repository.

```text
terraform-state/
└── homelab/
    ├── semaphoreui/terraform.tfstate                 SemaphoreUI/provisioning
    ├── scriptorium/terraform.tfstate                 Scriptorium/provisioning
    └── devopslabs/proxmox-vms/terraform.tfstate      DevOpsLabs/proxmox-vms
```

- **One state per project**, not per server and not one for everything. A mistake or a lock only affects that project, and things managed together stay together: the three lab VMs share a state.
- **The Proxmox node is not in the key.** A VM can move to another node without moving its state.
- **`homelab/` leaves room for other environments**, such as `cloud/`. Use a new prefix instead of Terraform workspaces, which hide which environment you are changing.
- **The state of `memory-alpha` stays local**, in `RustFS/provisioning/`. In its own bucket it would be out of reach exactly when the VM has to be rebuilt. `pull-backup.sh` saves a copy.

## Move a project

Do one at a time, starting with `Scriptorium/provisioning`. Nobody else may be running Terraform on it.

```bash
cd ~/Projects/Infra/RustFS
./scripts/migrate-state.sh Scriptorium/provisioning
./scripts/migrate-state.sh SemaphoreUI/provisioning
```

The script writes `backend.tf` in the project, copies the state, and checks that the resources and the plan are the same as before. If not, it goes back to the local state. It never overwrites a state that is already in the bucket.

After a failed try, a copy may remain in the bucket. Check that it is not in use, then delete it in the console before trying again.

Afterwards, commit `backend.tf` and `.terraform.lock.hcl`. Other computers with the project need `terraform init -reconfigure`.

### DevOpsLabs/proxmox-vms

The local state of this project is **empty**, so the script refuses it. Before adding a `backend.tf`, find out which case applies:

- **The VMs (100 to 102 on `defiant`) do not exist.** There is nothing to move. Copy `backend.tf` from another project and change the key to `homelab/devopslabs/proxmox-vms/terraform.tfstate`.
- **They exist and Semaphore created them.** The state is in a task folder on the Semaphore VM:

  ```bash
  ssh paulo@192.168.1.40 'sudo find /var/lib/semaphore/tmp -name "terraform.tfstate*" -size +1k -ls'
  ```

  Copy it to `DevOpsLabs/proxmox-vms/terraform.tfstate` and run the script.
- **They exist and the state is lost.** Add `backend.tf`, then bring them in with `terraform import`.

With an empty state, `terraform apply` tries to create the VMs again.

## New project

Copy `backend.tf` from a project that was moved and change `key`. Two projects with the same key overwrite each other.

## Credentials

`backend.tf` has none. Terraform takes them from the environment:

- **This computer:** the `memory-alpha` profile, created by `configure-client.sh`. The `deploy.sh` scripts select it. When running Terraform by hand:

  ```bash
  export AWS_PROFILE=memory-alpha
  ```

- **Semaphore:** in the project's variable group, add these as environment variables, the second one as a secret:

  | Name | Value |
  |---|---|
  | `AWS_ACCESS_KEY_ID` | `semaphore` |
  | `AWS_SECRET_ACCESS_KEY` | `vault_rustfs_semaphore_secret`, from the vault |

## A lock was left behind

If Terraform is killed, its lock stays and the next run shows `Error acquiring the state lock`. The message says who holds it and since when. If that run is really over:

```bash
terraform force-unlock LOCK_ID
```

## Go back to an earlier state

Old versions are kept for 90 days. Only `admin` can read them, so do it on the VM:

```bash
ssh paulo@192.168.1.52
sudo -i
set -a; . /etc/default/rustfs; set +a
export RC_HOST_local="http://$RUSTFS_ACCESS_KEY:$RUSTFS_SECRET_KEY@127.0.0.1:9000"
rc ls --versions --json local/terraform-state/homelab/scriptorium/ \
  | jq -r '.items[] | select(.key | endswith(".tfstate")) | [.last_modified, .version_id] | @tsv'
rc cat --version-id VERSION_ID local/terraform-state/homelab/scriptorium/terraform.tfstate > /home/paulo/old.tfstate
chown paulo: /home/paulo/old.tfstate
```

Copy it to this computer and, in the project folder:

```bash
terraform state pull > before.tfstate      # keep the current one
terraform state push -force old.tfstate    # -force: its serial is older
terraform plan                             # must not want to create things that exist
```

Delete these files at the end, also on the VM: they hold secrets.
