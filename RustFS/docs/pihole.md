# Pi-hole: DNS records

Both names must resolve to **Nginx Proxy Manager** (192.168.1.200), not to the VM.

| Domain | IP |
|---|---|
| `s3.kode.expert` | `192.168.1.200` |
| `s3-console.kode.expert` | `192.168.1.200` |

In http://192.168.1.53/admin, go to **Settings → Local DNS Records** and add each one.

Check:

```bash
dig +short s3.kode.expert s3-console.kode.expert @192.168.1.53
```
