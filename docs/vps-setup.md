# VPS (domain-proxy) setup and monitoring

The VPS passes ports 80 and 443 through to Traefik on the homelab (`manoli-nas`, `100.78.21.44`), sending each visitor's address by PROXY protocol. It also runs fail2ban and Uptime Kuma. The stack is in `compose/domain-proxy/compose.yaml`.

First set up SSH access and the Docker context: see "Give doco-cd access to the VPS" in the [README](../README.md).

## Deploy

1. Make sure nothing else on the VPS uses ports 80, 443 or 3001, and that the provider's firewall allows 80 and 443.
2. Check that Tailscale access rules let `domain-proxy` reach `manoli-nas` on 80 and 443.
3. If UFW is enabled, allow the public ports. Tailscale traffic is normally accepted already.

   ```sh
   sudo ufw allow 80/tcp
   sudo ufw allow 443/tcp
   ```

4. Push to `main`. After a change to `compose/traefik/traefik.yml`, run `docker restart traefik` on the homelab.

## Test before changing DNS

From a device with Tailscale off:

```sh
curl -sI --resolve traefik.<DOMAIN>:443:<VPS_PUBLIC_IP> https://traefik.<DOMAIN>
```

- `403`: the tailnet allowlist works. Continue.
- `401`: Traefik thinks the visitor is on the tailnet. Run `docker stop haproxy` on the VPS and do not change DNS.
- No response or a TLS error: check `docker logs haproxy` (VPS) and `docker logs traefik` (homelab).

## DNS records (Cloudflare, all DNS only)

| Type | Name | Value |
|---|---|---|
| `A` | `traefik` | `100.78.21.44` |
| `A` | `@` | VPS public IP |
| `CNAME` | `*` | root domain |

Tailnet devices are normally directed to the homelab by [private DNS](dns.md) instead. Add the `traefik` record first. Every tailnet-only service needs its own `A` record to the homelab, or its traffic arrives from a public address and gets a `403`. Any router without `tailscale-only` (directly or through `infra-chain`) is public.

## Check the services

```sh
docker ps                                  # haproxy, fail2ban, uptime-kuma stay up
docker exec fail2ban fail2ban-client status # lists sshd and haproxy-flood
sudo ss -ltnp | grep 3001                  # bound to the Tailscale IP only
```

## Monitoring

Open `http://domain-proxy:3001` from a tailnet device and create the admin account.

| Name | Type | Target | Accepted status |
|---|---|---|---|
| Homelab | Ping | `100.78.21.44` | n/a |
| Traefik | HTTP(s) | `https://traefik.<DOMAIN>` | `401` |
| Public path | HTTP(s) | `https://status-check.<DOMAIN>` | `404` |

- Turn on certificate expiry notification for the HTTP monitors.
- Use a 60-second interval with 2 or 3 retries.
- Under Settings → Notifications, use a channel that is not hosted on the homelab, and test it.
- Uptime Kuma cannot report that the VPS itself is down. Use an external monitor for that.

History is stored in the `uptime_kuma_data` volume. Back it up after configuring monitors.
