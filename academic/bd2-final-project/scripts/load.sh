#!/usr/bin/env bash
# Loads the BD2 final project into PostgreSQL:
#   1. creates the production and staging (HML) databases if they are missing;
#   2. runs prod/*.sql on the production database, in name order;
#   3. runs hml/*.sql on the staging database, in name order.
#
# Connection comes only from the standard libpq variables (PGHOST, PGPORT,
# PGUSER, PGPASSWORD). Empty PGHOST = local Unix socket (docker initdb).
#
#   PROD_DB  production database name (default: db_consultpsi)
#   HML_DB   staging database name    (default: <PROD_DB>_hml)
#
# How the staging database reaches production through postgres_fdw
# (the connection is made BY THE SERVER, not by this script):
#   FDW_HOST      unset (Docker) = Unix socket inside the container;
#                 localhost      = PostgreSQL installed on this machine
#   FDW_PORT      default: PGPORT, then 5432          (only with FDW_HOST)
#   FDW_USER      default: the connecting user
#   FDW_PASSWORD  default: PGPASSWORD                 (only with FDW_HOST)
#
# Safe to run more than once: every SQL script is idempotent.
set -euo pipefail
shopt -s nullglob

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROD_DB="${PROD_DB:-db_consultpsi}"
HML_DB="${HML_DB:-${PROD_DB}_hml}"

# psql variables for hml/01_fdw.sql. Nothing is passed in Docker mode, so the
# script keeps its defaults (socket, no password).
FDW_ARGS=(-v prod_db="$PROD_DB")
if [[ -n "${FDW_HOST:-}" ]]; then
    FDW_ARGS+=(-v fdw_host="$FDW_HOST" -v fdw_port="${FDW_PORT:-${PGPORT:-5432}}")
    fdw_password="${FDW_PASSWORD:-${PGPASSWORD:-}}"
    if [[ -n "$fdw_password" ]]; then
        FDW_ARGS+=(-v fdw_password="$fdw_password")
    fi
fi
if [[ -n "${FDW_USER:-}" ]]; then
    FDW_ARGS+=(-v fdw_user="$FDW_USER")
fi

run_psql() {
    psql -X -q -v ON_ERROR_STOP=1 "$@"
}

create_database_if_missing() {
    local name="$1"
    local exists
    # psql only expands :'var' / :"var" in text read from stdin or -f, not in -c.
    exists="$(run_psql -d postgres -tA -v name="$name" \
        <<< "SELECT 1 FROM pg_database WHERE datname = :'name';")"
    if [[ "$exists" != "1" ]]; then
        echo "==> creating database $name"
        run_psql -d postgres -v name="$name" <<< 'CREATE DATABASE :"name";'
    fi
}

create_database_if_missing "$PROD_DB"
create_database_if_missing "$HML_DB"

for file in "$PROJECT_DIR"/prod/*.sql; do
    echo "==> [$PROD_DB] $(basename "$file")"
    run_psql -d "$PROD_DB" -f "$file"
done

for file in "$PROJECT_DIR"/hml/*.sql; do
    echo "==> [$HML_DB] $(basename "$file")"
    run_psql -d "$HML_DB" "${FDW_ARGS[@]}" -f "$file"
done

echo "==> done: $PROD_DB (production) and $HML_DB (staging) are loaded"
