# proxmox-vms

Cria no Proxmox `defiant` (192.168.1.199) as VMs:

| VM | ID | IP |
|---|---|---|
| debian-13-devops | 100 | 192.168.1.210 |
| debian-14-devops | 101 | 192.168.1.211 |
| fedora-45-devops | 102 | 192.168.1.212 |

4 GB RAM, 2 vCPU, disco 25 GB (SSD/discard), DNS 192.168.1.53, user `paulo` (senha + chave `~/.ssh/id_ed25519.pub`).
O cloud-init instala `cloud-init` e `qemu-guest-agent` e atualiza todos os pacotes.

## Pré-requisitos (no node, como root)

```bash
# 1. API token (copiar o "value" para terraform.tfvars)
pveum user token add root@pam terraform --privsep 0

# 2. Ativar os conteúdos "import" e "snippets" no storage
pvesm set local-btrfs --content images,rootdir,iso,vztmpl,backup,snippets,import
```

3. Acesso SSH `root@192.168.1.199` com a chave no ssh-agent (`ssh-add ~/.ssh/id_ed25519`).
4. Terraform >= 1.6 instalado localmente.

## Uso

```bash
terraform init
terraform plan
terraform apply
```

Validar numa VM: `cloud-init status --wait` e `systemctl is-active qemu-guest-agent`.

> A imagem do Debian 14 (forky) é *daily* — forky ainda não foi lançado.
