#!/usr/bin/env bash
# Smoke-check stage 3 Compose slice (Redpanda + Connect + ClickHouse).
# Does not talk to Neon and does not register a connector.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
COMPOSE_DIR="$ROOT/compose"

fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { echo "OK: $*"; }

command -v docker >/dev/null || fail "docker not found"
command -v curl >/dev/null || fail "curl not found"

cd "$COMPOSE_DIR"

echo "== docker compose ps =="
docker compose --env-file ../.env ps || fail "compose ps failed (is the stack up?)"

echo
echo "== Redpanda cluster health =="
docker exec portfolio-redpanda rpk cluster health \
  | grep -E 'Healthy:.+true' >/dev/null \
  || fail "Redpanda not healthy"
ok "Redpanda healthy"

echo
echo "== Kafka Connect REST =="
curl -sf http://localhost:8083/ >/dev/null || fail "Connect :8083 not responding"
CONNECTORS="$(curl -sf http://localhost:8083/connectors)"
[[ "$CONNECTORS" == "[]" || "$CONNECTORS" == *"["* ]] || fail "unexpected /connectors body: $CONNECTORS"
ok "Connect REST up (connectors=$CONNECTORS) — empty list is expected in stage 3"

echo
echo "== ClickHouse ping =="
PING="$(curl -sf http://localhost:8123/ping)"
[[ "$PING" == "Ok." || "$PING" == "Ok" ]] || fail "ClickHouse ping got: $PING"
ok "ClickHouse HTTP ping"

echo
echo "Stage 3 smoke passed. Next stage: register Debezium connector → raw ClickHouse."
