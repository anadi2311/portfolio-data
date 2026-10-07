#!/usr/bin/env bash
# Apply ClickHouse DDL (stage 4). Safe to re-run (IF NOT EXISTS).
# Use this when the CH volume already existed from stage 3 (init scripts skipped).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
INIT="$ROOT/clickhouse/init"

fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { echo "OK: $*"; }

docker exec portfolio-clickhouse clickhouse-client -q "SELECT 1" >/dev/null \
  || fail "ClickHouse not reachable (is compose up?)"

for f in 01_databases.sql 02_raw_tables.sql 03_kafka_ingest.sql; do
  path="$INIT/$f"
  [[ -f "$path" ]] || fail "missing $path"
  echo "== apply $f =="
  docker exec -i portfolio-clickhouse clickhouse-client --multiquery < "$path"
  ok "$f"
done

echo
echo "Tables in database raw:"
docker exec portfolio-clickhouse clickhouse-client -q "SHOW TABLES FROM raw"
