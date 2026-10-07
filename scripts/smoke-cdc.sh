#!/usr/bin/env bash
# Smoke stage 4: connector RUNNING + raw tables exist + optional row counts.
set -euo pipefail

CONNECT_URL="${CONNECT_URL:-http://localhost:8083}"
NAME="${CONNECTOR_NAME:-portfolio-neon}"

fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { echo "OK: $*"; }

echo "== connector status =="
STATUS="$(curl -sf "$CONNECT_URL/connectors/$NAME/status")" \
  || fail "connector $NAME missing — run scripts/register-connector.sh"
echo "$STATUS" | python3 -m json.tool
STATE="$(echo "$STATUS" | python3 -c 'import json,sys; print(json.load(sys.stdin)["connector"]["state"])')"
TASK="$(echo "$STATUS" | python3 -c 'import json,sys; d=json.load(sys.stdin); print(d["tasks"][0]["state"] if d.get("tasks") else "NONE")')"
[[ "$STATE" == "RUNNING" && "$TASK" == "RUNNING" ]] || fail "want RUNNING/RUNNING, got $STATE/$TASK"
ok "connector RUNNING"

echo
echo "== Redpanda topics (portfolio.public.*) =="
COUNT=0
for i in $(seq 1 15); do
  docker exec portfolio-redpanda rpk topic list | grep -E 'NAME|portfolio\.public\.' || true
  COUNT="$(docker exec portfolio-redpanda rpk topic list | grep -c 'portfolio\.public\.' || true)"
  if [[ "$COUNT" -ge 1 ]]; then
    break
  fi
  echo "  waiting for topics (snapshot)… attempt $i"
  sleep 2
done
[[ "$COUNT" -ge 1 ]] || fail "no portfolio.public.* topics yet (check connector status / Connect logs)"
ok "found $COUNT CDC topic(s)"

echo
echo "== ClickHouse raw table counts =="
for t in lesson_start lesson_finish lesson_reaction lesson_visit highlight; do
  n="$(docker exec portfolio-clickhouse clickhouse-client -q "SELECT count() FROM raw.$t")"
  echo "  raw.$t = $n"
done
ok "raw tables queryable (0 rows is OK until product events / snapshot land)"

echo
echo "Stage 4 smoke passed."
echo "Generate traffic in Portfolio (clap, open lesson, finish Check), then re-check counts."
