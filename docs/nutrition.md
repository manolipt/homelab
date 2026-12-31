# Nutrition: Mealie and SparkyFitness

One stack, run from `compose/nutrition/`. [Mealie](https://mealie.io) holds recipes and meal plans. [SparkyFitness](https://github.com/CodeWithCJ/SparkyFitness) is the food diary and calorie tracker, and reads food data from Mealie. Both use the [shared PostgreSQL](postgres.md).

The web apps are tailnet only, so devices need the [private DNS](dns.md) set up. The two MCP endpoints are **public**, so that hosted clients can reach them.

| Service | URL |
|---|---|
| Mealie | `https://meals.<DOMAIN>` |
| Mealie MCP | `https://meals-mcp.<DOMAIN>/mcp` |
| SparkyFitness | `https://fitness.<DOMAIN>` |
| SparkyFitness MCP | `https://fitness-mcp.<DOMAIN>/mcp` |

## Setup

1. Create these items in the `Homelab` vault:

   | Item | Field | Value |
   |---|---|---|
   | `Mealie` | `db-password` | output of `openssl rand -hex 24` |
   | `Mealie` | `api-key` | `placeholder` for now |
   | `Mealie` | `mcp-token` | output of `openssl rand -hex 32` |
   | `SparkyFitness` | `db-password` | output of `openssl rand -hex 24` |
   | `SparkyFitness` | `app-db-password` | output of `openssl rand -hex 24` |
   | `SparkyFitness` | `encryption-key` | output of `openssl rand -hex 32` |
   | `SparkyFitness` | `auth-secret` | output of `openssl rand -hex 32` |
   | `SparkyFitness` | `admin-email` | the email you will sign up with |

   Keep `encryption-key` safe. Stored provider API keys can't be decrypted without it.

2. Add public DNS records for `meals`, `meals-mcp`, `fitness` and `fitness-mcp`, matching the ones for `budget` and `budget-mcp`. Skip this if a wildcard record covers them.
3. Create the SparkyFitness data directories on the homelab. Its containers run as UID 1000.

   ```sh
   ssh -t homelab 'sudo mkdir -p /srv/storage/apps/sparkyfitness/{backup,uploads} && sudo chown -R 1000:1000 /srv/storage/apps/sparkyfitness'
   ```

4. Push to `main` to deploy. **The `nutrition` deployment reports a failure at this point**: the Mealie MCP server exits until it has a real API key. The other services run.
5. Open `https://meals.<DOMAIN>` and sign in as `changeme@example.com` with password `MyPassword`. Change both right away.
6. In Mealie, open your profile → API Tokens, create a token, and save it as `api-key` in 1Password.
7. Redeploy the stack so it picks up the new key. A change in 1Password alone does not trigger a push webhook.
8. Open `https://fitness.<DOMAIN>` and sign up with the admin email. Then set `SPARKY_FITNESS_DISABLE_SIGNUP` to `"true"` and push.
9. In SparkyFitness, set your time zone and goals. Under Settings → Food & Exercise Data Providers, add Mealie with URL `http://mealie:9000` and a Mealie API token.

## MCP clients

| Server | Header |
|---|---|
| Mealie | `Authorization: Bearer <mcp-token>` |
| SparkyFitness | `Authorization: Bearer <key>` |

For the SparkyFitness key, go to Settings → Developer & Integrations → API Key Management in the web app. Choose read-only if the client should not log anything. OAuth sign-in (used by the Claude.ai and Gemini apps) is not routed here.

The Mealie MCP server is [rldiao/mealie-mcp-server](https://github.com/rldiao/mealie-mcp-server), built on the homelab from a pinned commit. It has **no authentication of its own**. Traefik only routes requests that carry the token, so:

- A missing or wrong token gets a 404, not a 401.
- The token is stored in the container's labels, readable by anyone with Docker or Traefik dashboard access.
- Never publish its port or route to it without the token rule.

It can change and delete recipes, meal plans and shopping lists. If `mcp-token` may have leaked, change it and redeploy.

## Database role

The provisioner creates the restricted `sparkyfitness_app` role, so SparkyFitness has no permission to create roles. If an upgrade ever needs a new role, its migration fails; add the role in `compose/postgres/provision.sh`.

## Backups

Back up the databases in the [shared PostgreSQL](postgres.md), Mealie's images in `/srv/storage/apps/mealie/data`, and `/srv/storage/apps/sparkyfitness/`.

## License

SparkyFitness is free for non-commercial use only.
