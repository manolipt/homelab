# Jellyfin

Runs on the homelab from `jellyfin/compose.yaml`. Media is mounted read-only from `/srv/storage/media/library` and appears in Jellyfin as `/media`.

## First run

Jellyfin lets whoever reaches the setup wizard first create the admin account, so the stack starts with its public route turned off.

1. Deploy, then open `http://100.78.21.44:8096` from a tailnet device.
2. Finish the wizard with a strong admin password, and add libraries from `/media`.
3. Under Dashboard → Networking, set **Known proxies** to `traefik`, then run `docker restart jellyfin`. Without this, every visitor appears to come from Traefik's local address.
4. In `jellyfin/compose.yaml`, set `traefik.enable` to `"true"` and delete the `ports` block. Commit and push.
5. Check `https://jellyfin.<DOMAIN>` with Tailscale off.

## Notes

- The service is public. Video streams pass through the VPS and count against its bandwidth.
- Monitor `https://jellyfin.<DOMAIN>/health` in Uptime Kuma, expecting `200`.
