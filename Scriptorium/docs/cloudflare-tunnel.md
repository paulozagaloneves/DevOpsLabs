# Cloudflare Tunnel

cloudflared runs in LXC 115 on `reliant` (192.168.1.30) and reads `/etc/cloudflared/config.yml`. Do this only after the rehearsal.

1. Open a shell in the container and back up the file:

   ```bash
   ssh root@192.168.1.198
   pct enter 115
   cp /etc/cloudflared/config.yml /etc/cloudflared/config.yml.bak
   ```

2. Add these two lines under `ingress:`, above the last rule (the one without `hostname`):

   ```yaml
     - hostname: scriptorium.kode.expert
       service: http://192.168.1.51:8080
   ```

3. Check the file, create the DNS record and restart:

   ```bash
   cloudflared tunnel --config /etc/cloudflared/config.yml ingress validate
   cloudflared tunnel route dns f1a9615b-0fdb-4207-95b3-6c895718c08b scriptorium.kode.expert
   systemctl restart cloudflared
   ```

   The restart interrupts the other sites on this tunnel for a few seconds.

4. In the Cloudflare dashboard, for `kode.expert`, turn on **SSL/TLS → Edge Certificates → Always Use HTTPS**. Leave Rocket Loader off for this hostname: the site's security policy blocks it.

5. Check from outside the house, for example on mobile data:

   ```bash
   curl -sI https://scriptorium.kode.expert/ | head -1                                          # HTTP/2 200
   curl -s -o /dev/null -w '%{http_code}\n' https://scriptorium.kode.expert/linux-labs/assets/js/main.js   # 401
   ```

To close the site again, remove the two lines and restart cloudflared.
