# Actual Budget

Runs on the homelab from `compose/actual/compose.yaml`. Actual Budget is tailnet only, so devices need the [private DNS](dns.md) set up. The MCP server is **public**, so that hosted clients such as Grok can reach it.

| Service | URL |
|---|---|
| Actual Budget | `https://budget.<DOMAIN>` |
| MCP server | `https://budget-mcp.<DOMAIN>/http` |

## Before the first deploy

Create an item named `Actual Budget` in the `Homelab` vault with these fields:

| Field | Value |
|---|---|
| `password` | the Actual server password |
| `sync-id` | in Actual, Settings → Show advanced settings → Sync ID |
| `mcp-token` | output of `openssl rand -hex 32` |

Point the `/data` mount at the existing data directory. For a new install, put any placeholder in `sync-id`, create the server password and budget in Actual, then save the real values and redeploy.

## MCP client

Only `/http` is routed, and it is rate limited. The bearer token is the only thing protecting read access to the budget, so keep it secret. If it may have leaked, change `mcp-token` in 1Password and redeploy.

Use the HTTP URL above with the header `Authorization: Bearer <mcp-token>`. The server is read-only. To allow changes, set `MCP_READ_ONLY` to `"false"`.

If the budget has end-to-end encryption, the MCP server also needs `ACTUAL_BUDGET_PASSWORD`.
