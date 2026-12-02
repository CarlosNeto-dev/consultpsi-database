#!/usr/bin/env bash
# Drops the production and staging databases, creates them again and loads
# every project script (see load.sh). Use it to start from a clean state.
#
# Inside the dev container:  bash academic/bd2-final-project/scripts/reset-and-load.sh
#
# Connection comes from the standard libpq variables (PGHOST, PGUSER,
# PGPASSWORD...), which the workspace container already sets.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PROD_DB="${PROD_DB:-db_consultpsi}"
export HML_DB="${HML_DB:-${PROD_DB}_hml}"

echo "==> dropping $HML_DB and $PROD_DB"
# Connected to the maintenance database "postgres": a database cannot be
# dropped while you are connected to it. WITH (FORCE) closes other sessions
# (for example SQLTools) and the postgres_fdw connection from staging.
psql -X -q -v ON_ERROR_STOP=1 -d postgres -v prod_db="$PROD_DB" -v hml_db="$HML_DB" <<'SQL'
DROP DATABASE IF EXISTS :"hml_db" WITH (FORCE);
DROP DATABASE IF EXISTS :"prod_db" WITH (FORCE);
SQL

bash "$SCRIPT_DIR/load.sh"
