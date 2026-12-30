# Private DNS for the tailnet

CoreDNS runs on the homelab (`compose/coredns/`). Tailnet devices use it for the domain only, so `<DOMAIN>` and every name under it resolve to `100.78.21.44` and traffic skips the VPS. Everyone else still uses the Cloudflare records.

## Setup

1. On the homelab, check that nothing already listens on the Tailscale address, port 53. Then push to deploy.

   ```sh
   sudo ss -lntup | grep ':53 '
   ```

2. Test from a tailnet device before changing Tailscale:

   ```sh
   dig @100.78.21.44 media.<DOMAIN> +short   # 100.78.21.44
   ```

3. On the VPS, stop using tailnet DNS, so that Uptime Kuma's public-path monitor keeps going through the public route:

   ```sh
   sudo tailscale set --accept-dns=false
   ```

4. In the Tailscale admin console, open DNS → Nameservers → Add nameserver → Custom. Enter `100.78.21.44`, turn on **Restrict to domain** (split DNS), and enter the domain.

Tailscale access rules must let your devices reach `manoli-nas` on port 53, over both UDP and TCP.

## Things to know

- Every name under the domain resolves to the homelab on the tailnet. A subdomain hosted elsewhere would need an exception in `compose/coredns/config/Corefile`.
- After editing the Corefile, run `docker restart coredns`.
- If the homelab or CoreDNS is down, tailnet devices can't resolve the domain.
- A browser or device with its own encrypted DNS setting can bypass this, and then goes through the VPS.
- Keep the Cloudflare `traefik` record. The VPS still uses it for its Traefik monitor.
