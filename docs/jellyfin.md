# Jellyfin

Runs on the homelab from `compose/jellyfin/compose.yaml`, public at `https://media.<DOMAIN>`. It reuses the existing config in `/srv/storage/apps/jellyfin/config`, with custom fonts from `/srv/storage/apps/jellyfin/fonts`. Media is mounted read-only from `/srv/storage/media/library` and appears in Jellyfin as `/media`.

Under Dashboard → Networking, set **Known proxies** to `traefik`, then run `docker restart jellyfin`. Without this, every visitor appears to come from Traefik's local address.

## Starting from an empty config

Jellyfin lets whoever reaches the setup wizard first create the admin account, so keep the public route off until that's done.

1. In the compose file, set `traefik.enable` to `"false"` and uncomment the `ports` block. Commit and push.
2. Open `http://100.78.21.44:8096` from a tailnet device, finish the wizard with a strong admin password, and add libraries from `/media`.
3. Set `traefik.enable` back to `"true"`, comment out `ports`, commit and push.

## Notes

- The service is public. Video streams pass through the VPS and count against its bandwidth.
- Monitor `https://media.<DOMAIN>/health` in Uptime Kuma, expecting `200`.
