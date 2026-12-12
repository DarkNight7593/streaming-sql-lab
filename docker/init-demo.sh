#!/bin/sh
set -eu
psql -X -U "$POSTGRES_USER" -d "$POSTGRES_DB" -v ON_ERROR_STOP=1 -v n="${DEMO_ROWS:-10000}" -f /workspace/sql/init.sql
