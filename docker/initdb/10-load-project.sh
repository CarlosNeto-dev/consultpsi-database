#!/usr/bin/env bash
# docker-entrypoint-initdb.d hook: runs only on the first start, when the
# data volume is empty. Loads the BD2 final project (mounted at /project)
# into the production database and creates + loads the staging database.
#
# The entrypoint may source this file instead of executing it, so it does
# not change shell options; the loader runs in its own bash process.
PGHOST=/var/run/postgresql \
PGUSER="$POSTGRES_USER" \
PROD_DB="$POSTGRES_DB" \
HML_DB="${POSTGRES_DB}_hml" \
    bash /project/scripts/load.sh
