#!/usr/bin/env bash
# One-shot (or restart-safe) Superset metadata init for the Compose lab.
set -euo pipefail

echo "== superset db upgrade =="
superset db upgrade

echo "== create admin (ok if exists) =="
superset fab create-admin \
  --username "${SUPERSET_ADMIN_USERNAME:-admin}" \
  --firstname Lab \
  --lastname Analyst \
  --email "${SUPERSET_ADMIN_EMAIL:-admin@example.com}" \
  --password "${SUPERSET_ADMIN_PASSWORD:-admin}" \
  || true

echo "== superset init =="
superset init

echo "== register ClickHouse marts URI (ok if exists) =="
# clickhouse-connect SQLAlchemy dialect. Host is Compose DNS, not localhost.
CH_USER="${CLICKHOUSE_USER:-default}"
CH_PASS="${CLICKHOUSE_PASSWORD:-portfolio_lab}"
CH_URI="clickhousedb://${CH_USER}:${CH_PASS}@clickhouse:8123/marts"
superset set-database-uri \
  --database-name "ClickHouse marts (lab)" \
  --uri "${CH_URI}" \
  || true

echo "== init done; starting web =="
exec /usr/bin/run-server.sh
