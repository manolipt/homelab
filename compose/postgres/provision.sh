#!/bin/sh
# Safe to run repeatedly. Never drops anything.
set -eu

sql() {
  psql -v ON_ERROR_STOP=1 "$@"
}

# role <name> <password>: a login role with no special privileges
role() {
  sql -v name="$1" -v password="$2" <<'SQL'
SELECT format('CREATE ROLE %I LOGIN', :'name')
  WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = :'name') \gexec
ALTER ROLE :"name" PASSWORD :'password';
SQL
}

# app <name> <password>: a role and a database of the same name that it owns
app() {
  role "$1" "$2"
  sql -v name="$1" <<'SQL'
SELECT format('CREATE DATABASE %I OWNER %I', :'name', :'name')
  WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = :'name') \gexec
-- Other apps' roles can't connect to this database
REVOKE CONNECT, TEMPORARY ON DATABASE :"name" FROM PUBLIC;
SQL
}

app mealie "$MEALIE_DB_PASSWORD"

# SparkyFitness runs its queries as a second, restricted role. Creating it here
# means the owner role doesn't need permission to create roles.
app sparkyfitness "$SPARKYFITNESS_DB_PASSWORD"
role sparkyfitness_app "$SPARKYFITNESS_APP_DB_PASSWORD"
sql -c 'GRANT CONNECT, TEMPORARY ON DATABASE sparkyfitness TO sparkyfitness_app'
