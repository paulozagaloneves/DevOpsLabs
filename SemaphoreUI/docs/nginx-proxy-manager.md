# Nginx Proxy Manager: proxy host

NPM runs on 192.168.1.200. The VM firewall accepts port 3000 from the whole internal network (192.168.1.0/24), which includes NPM.

## Create the proxy host

Open the NPM admin UI and go to **Hosts → Proxy Hosts → Add Proxy Host**.

### Details tab

| Field | Value |
|---|---|
| Domain Names | `semaphoreui.kode.expert` |
| Scheme | `http` |
| Forward Hostname / IP | `192.168.1.40` |
| Forward Port | `3000` |
| Cache Assets | off |
| Block Common Exploits | on |
| **Websockets Support** | **on**, required for live task output |

### SSL tab

| Field | Value |
|---|---|
| SSL Certificate | Request a new certificate (Let's Encrypt), or pick an existing `*.kode.expert` wildcard |
| Force SSL | on |
| HTTP/2 Support | on |
| HSTS Enabled | on (optional) |

If `semaphoreui.kode.expert` is not reachable from the internet, use **Use a DNS Challenge** with your DNS provider's API credentials, or reuse a wildcard certificate.

### Advanced tab (optional)

Large uploads, such as inventory or repository files, and long-running task output can benefit from:

```nginx
client_max_body_size 50m;
proxy_read_timeout 300s;
proxy_send_timeout 300s;
```

## Semaphore side

`web_host` in `/etc/semaphore/config.json` is set to `https://semaphoreui.kode.expert` (variable `semaphore_web_host` in `setup/group_vars/all/vars.yml`). Semaphore uses it to build links, so it must match the public URL.

## Verify

```bash
curl -sI https://semaphoreui.kode.expert | head -1     # HTTP/2 200
curl -s  https://semaphoreui.kode.expert/api/ping      # pong
```

Then log in, run any task and check that its output streams live. If it only appears after a page refresh, Websockets Support is off.
