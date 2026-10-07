#!/usr/bin/env bash
# Register (or update) the Debezium Postgres connector on Kafka Connect.
# Reads DATABASE_CDC_URL from portfolio-data/.env — never prints the password.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ENV_FILE="$ROOT/.env"
TEMPLATE="$ROOT/debezium/postgres-connector.json"
CONNECT_URL="${CONNECT_URL:-http://localhost:8083}"

fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { echo "OK: $*"; }

[[ -f "$ENV_FILE" ]] || fail "missing $ENV_FILE — copy .env.example and set DATABASE_CDC_URL"
[[ -f "$TEMPLATE" ]] || fail "missing $TEMPLATE"

# shellcheck disable=SC1090
set -a
# shellcheck disable=SC1091
source "$ENV_FILE"
set +a

[[ -n "${DATABASE_CDC_URL:-}" ]] || fail "DATABASE_CDC_URL unset in .env"
[[ "$DATABASE_CDC_URL" != *"USER:PASSWORD"* ]] || fail "DATABASE_CDC_URL still has placeholder USER:PASSWORD"
[[ "$DATABASE_CDC_URL" != *"-pooler"* ]] || fail "DATABASE_CDC_URL must be the Neon DIRECT host (no -pooler)"

CDC_PUBLICATION="${CDC_PUBLICATION:-portfolio_cdc}"
CDC_SLOT_NAME="${CDC_SLOT_NAME:-debezium_portfolio}"

# Parse URL without echoing secrets.
PARSE_OUT="$(python3 - <<'PY'
import os, sys
from urllib.parse import urlparse, unquote
u = urlparse(os.environ["DATABASE_CDC_URL"])
if u.scheme not in ("postgres", "postgresql"):
    print("DATABASE_CDC_URL must be postgresql://…", file=sys.stderr)
    sys.exit(1)
host = u.hostname or ""
if "-pooler" in host:
    print("hostname contains -pooler; use the direct Neon host", file=sys.stderr)
    sys.exit(1)
port = str(u.port or 5432)
user = unquote(u.username or "")
password = unquote(u.password or "")
dbname = (u.path or "/").lstrip("/") or "neondb"
# Drop URL query params (e.g. channel_binding) — connector sets sslmode separately.
def sh(s):
    return "'" + s.replace("'", "'\"'\"'") + "'"
print(f"CDC_HOST={sh(host)}")
print(f"CDC_PORT={sh(port)}")
print(f"CDC_USER={sh(user)}")
print(f"CDC_PASSWORD={sh(password)}")
print(f"CDC_DBNAME={sh(dbname)}")
PY
)" || fail "could not parse DATABASE_CDC_URL"
eval "$PARSE_OUT"

ok "parsed CDC host=$CDC_HOST port=$CDC_PORT db=$CDC_DBNAME user=$CDC_USER (password hidden)"

curl -sf "$CONNECT_URL/" >/dev/null || fail "Connect REST not up at $CONNECT_URL"

export TEMPLATE CDC_HOST CDC_PORT CDC_USER CDC_PASSWORD CDC_DBNAME CDC_PUBLICATION CDC_SLOT_NAME
PAYLOAD="$(python3 - <<'PY'
import json, os
from pathlib import Path
tmpl = json.loads(Path(os.environ["TEMPLATE"]).read_text())
cfg = tmpl["config"]
repl = {
    "${CDC_HOST}": os.environ["CDC_HOST"],
    "${CDC_PORT}": os.environ["CDC_PORT"],
    "${CDC_USER}": os.environ["CDC_USER"],
    "${CDC_PASSWORD}": os.environ["CDC_PASSWORD"],
    "${CDC_DBNAME}": os.environ["CDC_DBNAME"],
    "${CDC_PUBLICATION}": os.environ["CDC_PUBLICATION"],
    "${CDC_SLOT_NAME}": os.environ["CDC_SLOT_NAME"],
}
for k, v in list(cfg.items()):
    if isinstance(v, str):
        for a, b in repl.items():
            v = v.replace(a, b)
        cfg[k] = v
print(json.dumps(tmpl))
PY
)"

NAME="$(python3 -c 'import json,sys; print(json.loads(sys.argv[1])["name"])' "$PAYLOAD")"

if curl -sf "$CONNECT_URL/connectors/$NAME" >/dev/null 2>&1; then
  echo "== updating connector $NAME =="
  # Update config only
  CONFIG="$(python3 -c 'import json,sys; print(json.dumps(json.loads(sys.argv[1])["config"]))' "$PAYLOAD")"
  curl -sf -X PUT -H 'Content-Type: application/json' \
    --data "$CONFIG" \
    "$CONNECT_URL/connectors/$NAME/config" >/dev/null \
    || fail "PUT config failed"
else
  echo "== creating connector $NAME =="
  curl -sf -X POST -H 'Content-Type: application/json' \
    --data "$PAYLOAD" \
    "$CONNECT_URL/connectors" >/dev/null \
    || fail "POST connector failed (check Connect logs + Neon publication)"
fi

echo "== waiting for RUNNING =="
for i in $(seq 1 30); do
  STATE="$(curl -sf "$CONNECT_URL/connectors/$NAME/status" | python3 -c 'import json,sys; print(json.load(sys.stdin)["connector"]["state"])')"
  TASK="$(curl -sf "$CONNECT_URL/connectors/$NAME/status" | python3 -c 'import json,sys; d=json.load(sys.stdin); print(d["tasks"][0]["state"] if d.get("tasks") else "NONE")')"
  echo "  attempt $i: connector=$STATE task=$TASK"
  if [[ "$STATE" == "RUNNING" && "$TASK" == "RUNNING" ]]; then
    ok "connector $NAME RUNNING"
    echo
    echo "Topics will appear as portfolio.public.<table> after snapshot/streaming."
    echo "Next: scripts/smoke-cdc.sh"
    exit 0
  fi
  if [[ "$STATE" == "FAILED" || "$TASK" == "FAILED" ]]; then
    curl -sf "$CONNECT_URL/connectors/$NAME/status" | python3 -m json.tool >&2 || true
    fail "connector failed — see status trace above and Connect container logs"
  fi
  sleep 2
done

fail "timed out waiting for RUNNING"
