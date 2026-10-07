#!/usr/bin/env bash
# Seed Superset dataset on marts.fct_lesson_engagement (session cookie auth).
# Lab JWT tokens use numeric `sub`, which this Superset build rejects for API Bearer calls.
#
# Usage (repo root = portfolio-data/):
#   ./scripts/bootstrap-superset.sh
set -euo pipefail

BASE="${SUPERSET_URL:-http://localhost:8089}"
USER="${SUPERSET_ADMIN_USERNAME:-admin}"
PASS="${SUPERSET_ADMIN_PASSWORD:-admin}"
COOKIE_JAR="$(mktemp)"
trap 'rm -f "$COOKIE_JAR"' EXIT

echo "== wait for Superset at ${BASE} =="
for i in $(seq 1 90); do
  if curl -sf "${BASE}/health" >/dev/null 2>&1; then
    echo "healthy (${i})"
    break
  fi
  if [[ "$i" -eq 90 ]]; then
    echo "Superset not healthy at ${BASE}" >&2
    exit 1
  fi
  sleep 2
done

echo "== session login =="
LOGIN_HTML=$(curl -s -c "$COOKIE_JAR" -b "$COOKIE_JAR" "${BASE}/login/")
CSRF=$(printf '%s' "$LOGIN_HTML" | python3 -c '
import re, sys
html = sys.stdin.read()
m = re.search(r"name=\"csrf_token\"[^>]*value=\"([^\"]+)\"", html)
print(m.group(1) if m else "")
')
if [[ -z "$CSRF" ]]; then
  echo "Could not find login CSRF token" >&2
  exit 1
fi
curl -s -c "$COOKIE_JAR" -b "$COOKIE_JAR" -X POST "${BASE}/login/" \
  -H "Referer: ${BASE}/login/" \
  --data-urlencode "username=${USER}" \
  --data-urlencode "password=${PASS}" \
  --data-urlencode "csrf_token=${CSRF}" \
  -o /dev/null -w "login_http=%{http_code}\n"

# Fresh CSRF for API mutations (from cookie session)
API_CSRF=$(curl -s -b "$COOKIE_JAR" "${BASE}/api/v1/security/csrf_token/" \
  | python3 -c 'import json,sys; print(json.load(sys.stdin).get("result") or "")' || true)

AUTH_ARGS=(-b "$COOKIE_JAR" -H "Referer: ${BASE}/")
if [[ -n "${API_CSRF}" ]]; then
  AUTH_ARGS+=(-H "X-CSRFToken: ${API_CSRF}")
fi

echo "== find ClickHouse database =="
DBS=$(curl -sf "${AUTH_ARGS[@]}" "${BASE}/api/v1/database/")
DB_ID=$(printf '%s' "$DBS" | python3 -c '
import json, sys
rows = json.load(sys.stdin).get("result", [])
for row in rows:
    name = (row.get("database_name") or "").lower()
    if "clickhouse" in name:
        print(row["id"]); break
else:
    raise SystemExit("no ClickHouse database — wait for container init / set-database-uri")
')
echo "database_id=${DB_ID}"

echo "== ensure dataset marts.fct_lesson_engagement =="
CREATE_DS=$(curl -s -X POST "${BASE}/api/v1/dataset/" \
  "${AUTH_ARGS[@]}" -H 'Content-Type: application/json' \
  -d "{\"database\":${DB_ID},\"schema\":\"marts\",\"table_name\":\"fct_lesson_engagement\"}")
DS_ID=$(printf '%s' "$CREATE_DS" | python3 -c '
import json, sys
try:
    p = json.load(sys.stdin)
except Exception:
    print(""); raise SystemExit
print(p.get("id") or (p.get("result") or {}).get("id") or "")
' || true)

if [[ -z "${DS_ID}" ]]; then
  Q=$(python3 -c 'import urllib.parse; print(urllib.parse.quote("(filters:!((col:table_name,opr:eq,value:fct_lesson_engagement)))"))')
  LIST_DS=$(curl -sf "${AUTH_ARGS[@]}" "${BASE}/api/v1/dataset/?q=${Q}")
  DS_ID=$(printf '%s' "$LIST_DS" | python3 -c '
import json, sys
rows = json.load(sys.stdin).get("result", [])
print(rows[0]["id"] if rows else "")
')
fi

if [[ -z "${DS_ID}" ]]; then
  echo "Dataset create failed:" >&2
  echo "${CREATE_DS}" >&2
  exit 1
fi
echo "dataset_id=${DS_ID}"

curl -sf -X PUT "${BASE}/api/v1/dataset/${DS_ID}/refresh" \
  "${AUTH_ARGS[@]}" >/dev/null || true

echo "== smoke: list columns =="
curl -sf "${AUTH_ARGS[@]}" "${BASE}/api/v1/dataset/${DS_ID}" \
  | python3 -c '
import json, sys
p = json.load(sys.stdin)
result = p.get("result") or p
cols = [c.get("column_name") for c in (result.get("columns") or [])]
print("columns:", ", ".join(cols[:12]) or "(none yet — open dataset in UI to sync)")
' || true

echo "== seed charts + dashboard inside container =="
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
docker exec -i portfolio-superset python3 < "${ROOT}/scripts/seed_superset_charts.py"

cat <<EOF

OK — Superset lab is wired to ClickHouse marts.
  UI:         ${BASE}
  login:      ${USER} / ${PASS}
  database:   id=${DB_ID}  (ClickHouse marts)
  dataset:    id=${DS_ID}  marts.fct_lesson_engagement
  dashboard:  ${BASE}/superset/dashboard/author-lesson-engagement/
  charts:     Finish rate by lesson · Starts vs finishes by lesson

Dashboards → Author lesson engagement (or Charts list).
SQL Lab starter: portfolio-data/superset/sql/author_engagement.sql

Do NOT chart raw.* for finish rate — that metric is defined in dbt marts.
EOF
