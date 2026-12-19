# Pi-hole: DNS record

The name must resolve to **Nginx Proxy Manager** (192.168.1.200), not to the VM. NPM terminates TLS and forwards to the VM.

| Domain | IP |
|---|---|
| `semaphoreui.kode.expert` | `192.168.1.200` |

## Web UI (Pi-hole v6)

1. Open http://192.168.1.53/admin and log in.
2. Go to **Settings → Local DNS Records**.
3. Under **Local DNS records**, enter domain `semaphoreui.kode.expert` and IP `192.168.1.200`, then click **+**.

Alternatively, if NPM already has its own A record (for example `npm.kode.expert`), you can add a **Local CNAME record** `semaphoreui.kode.expert → npm.kode.expert` instead.

## CLI (on the Pi-hole host)

```bash
sudo pihole-FTL --config dns.hosts '["192.168.1.200 semaphoreui.kode.expert"]'
```

> This command **replaces** the whole `dns.hosts` list. Include the existing entries, which you can list with `sudo pihole-FTL --config dns.hosts`.

## Verify

```bash
dig +short semaphoreui.kode.expert @192.168.1.53
# 192.168.1.200
```
