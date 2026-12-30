# Deploy webhooks

GitHub notifies doco-cd of each push at `https://doco-cd.<DOMAIN>/v1/webhook`, through the VPS and Traefik. Polling stays on as a fallback.

## Setup

1. On the homelab, create the shared secret:

   ```sh
   openssl rand -hex 32 | tr -d '\n' | sudo tee /opt/secrets/webhook_secret >/dev/null
   sudo chmod 400 /opt/secrets/webhook_secret
   sudo cat /opt/secrets/webhook_secret; echo   # for GitHub; also save it in 1Password
   ```

2. Commit and push `compose/doco-cd/` on its own, and wait for doco-cd to update itself. This creates the `doco-cd-webhook` network that Traefik joins.

   ```sh
   docker network ls | grep doco-cd-webhook
   ```

3. Commit and push the Traefik changes.
4. In the GitHub repository, open Settings → Webhooks → Add webhook:

   | Field | Value |
   |---|---|
   | Payload URL | `https://doco-cd.<DOMAIN>/v1/webhook` |
   | Content type | `application/json` |
   | Secret | the value from step 1 |
   | SSL verification | enabled |
   | Events | just the push event |

5. Push a commit. Check the delivery under Recent Deliveries, and `docker logs doco-cd` on the homelab.

Once deliveries work, you can raise the polling `interval` in `compose/doco-cd/compose.yaml`, for example to `3600`.
