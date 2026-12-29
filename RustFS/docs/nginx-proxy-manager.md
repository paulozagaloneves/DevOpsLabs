# Nginx Proxy Manager: proxy hosts

Create two proxy hosts (**Hosts → Proxy Hosts → Add Proxy Host**).

| Field | S3 API | Console |
|---|---|---|
| Domain Names | `s3.kode.expert` | `s3-console.kode.expert` |
| Scheme | `http` | `http` |
| Forward Hostname / IP | `192.168.1.52` | `192.168.1.52` |
| Forward Port | `9000` | `9001` |
| Cache Assets | **off** | off |
| Block Common Exploits | **off**: it can reject valid S3 requests | off: the console also sends S3 requests |
| Websockets Support | off | on |
| SSL | `*.kode.expert` certificate, Force SSL, HTTP/2 | same |

In the **Advanced** tab of both:

```nginx
client_max_body_size 0;
proxy_request_buffering off;
proxy_read_timeout 300s;
proxy_send_timeout 300s;
```

Do not add a custom location, a path prefix or a different `Host` header. S3 requests are signed with the host and the path, so changing either gives `SignatureDoesNotMatch`.

## Check

```bash
curl -s -o /dev/null -w '%{http_code}\n' https://s3.kode.expert/health/ready                    # 200
curl -s -o /dev/null -w '%{http_code}\n' https://s3-console.kode.expert/rustfs/console/         # 200
./scripts/check-locking.sh                                                                      # OK: 1 writer got the lock...
```

Log in to the console as `admin`. The password is `vault_rustfs_root_password`:

```bash
cd setup && ansible-vault view group_vars/all/vault.yml
```
