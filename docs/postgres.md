# Shared PostgreSQL

One server for every app that needs PostgreSQL, run from `compose/postgres/`. Each app gets its own role and database, and one app's role cannot connect to another's database. No port is published: apps reach it as `postgres:5432` on the internal `postgres` Docker network.

## Before the first deploy

Create these in the `Homelab` vault. Use `openssl rand -hex 24` for each value.

| Item | Field |
|---|---|
| `Postgres` | `password` (superuser) |
| `Mealie` | `db-password` |
| `SparkyFitness` | `db-password`, `app-db-password` |

## Deployment order

doco-cd deploys stacks in parallel unless they declare [`depends_on`](https://doco.cd/latest/Deploy-Settings/#dependency-settings) in `.doco-cd.yml` (doco-cd 0.140.0 or later). Every stack that uses another stack's network must declare it, so that a deploy onto an empty host works.

## Adding an app

1. In `compose/postgres/provision.sh`, add `app <name> "$<NAME>_DB_PASSWORD"`.
2. Pass that variable to `postgres-provision` in `compose/postgres/compose.yaml`, and add its 1Password reference to both the `postgres` stack and the app's stack in `.doco-cd.yml`.
3. In the app's compose file, join the external `postgres` network.
4. Add `depends_on: [traefik, postgres]` to the app's stack in `.doco-cd.yml`. Leave out `traefik` if the app has no route.

`postgres-provision` is a doco-cd [one-shot service](https://doco.cd/latest/Advanced/Pre-Post-Deployment-Scripts/): it runs when the stack is deployed, exits, and fails the deployment if it fails. It creates what is missing and resets passwords to match 1Password. It never drops anything.

With plain `docker compose`, don't use `up --wait` on this stack: Compose reports the exited provisioner as a failure.

## Backups

**Nothing backs this up yet.** To dump every database by hand:

```sh
ssh homelab 'docker exec postgres pg_dumpall -U postgres' > postgres-backup.sql
```

## Major version upgrades

Changing the image to a new major version does not convert the existing data. Dump first, and restore into the new version.
