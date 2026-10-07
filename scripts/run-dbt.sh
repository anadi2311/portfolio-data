#!/usr/bin/env bash
# Run dbt against local ClickHouse (stage 5). Not GitHub Actions.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DBT_DIR="$ROOT/dbt"
ENV_FILE="$ROOT/.env"
VENV="$ROOT/.venv-dbt"

fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { echo "OK: $*"; }

[[ -f "$ENV_FILE" ]] || fail "missing $ENV_FILE"
set -a
# shellcheck disable=SC1091
source "$ENV_FILE"
set +a

export CLICKHOUSE_HOST="${CLICKHOUSE_HOST:-localhost}"
export CLICKHOUSE_HTTP_PORT="${CLICKHOUSE_HTTP_PORT:-8123}"
export CLICKHOUSE_USER="${CLICKHOUSE_USER:-default}"
export CLICKHOUSE_PASSWORD="${CLICKHOUSE_PASSWORD:-portfolio_lab}"
export DBT_PROFILES_DIR="$DBT_DIR"

if [[ ! -x "$VENV/bin/dbt" ]]; then
  echo "== creating venv + installing dbt-clickhouse =="
  # dbt is not ready for Python 3.14 yet — prefer 3.12.
  PY=""
  for c in python3.12 python3.11 python3; do
    if command -v "$c" >/dev/null 2>&1; then
      ver="$("$c" -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}")')"
      # shellcheck disable=SC2072
      if [[ "$ver" < "3.14" ]]; then
        PY="$c"
        break
      fi
    fi
  done
  [[ -n "$PY" ]] || fail "need Python 3.11–3.13 for dbt (3.14 breaks mashumaro)"
  echo "using $PY ($("$PY" --version))"
  "$PY" -m venv "$VENV"
  "$VENV/bin/pip" install -q --upgrade pip
  "$VENV/bin/pip" install -q "dbt-clickhouse>=1.8,<1.10"
fi

# profiles.yml from example if missing (uses env_var in YAML)
if [[ ! -f "$DBT_DIR/profiles.yml" ]]; then
  cp "$DBT_DIR/profiles.yml.example" "$DBT_DIR/profiles.yml"
  ok "wrote dbt/profiles.yml from example"
fi

cd "$DBT_DIR"
CMD="${1:-run}"
shift || true

echo "== dbt $CMD (ClickHouse $CLICKHOUSE_HOST:$CLICKHOUSE_HTTP_PORT) =="
"$VENV/bin/dbt" "$CMD" "$@"
