# dbt (stage 5) — transforms on ClickHouse

**Where jobs run (this stage):** on your laptop via `scripts/run-dbt.sh` → `dbt run`, talking to ClickHouse at `localhost:8123`.

**Interval runners:** Airflow DAG `portfolio_dbt_hourly` in Compose (paused by default; uses Compose DNS `clickhouse:8123`), or manual `run-dbt.sh`. Menu and lab steps live in the Portfolio Learn lesson `engineering/data-orchestration-and-bi` (Orchestration and BI). GitHub Actions for hourly dbt waits until ClickHouse is reachable from the cloud. Same SQL models move with you; only the *runner* changes.

```text
raw.* (CDC land)
   → stg_* views   (rename, FINAL dedupe)
   → fct_* tables  (finish_rate by lesson)
```

## Commands

```bash
# ClickHouse must be up (compose)
../scripts/run-dbt.sh run
../scripts/run-dbt.sh test
```

First run creates a local `.venv` and installs `dbt-clickhouse`.

## Models

| Path | Job |
|------|-----|
| `models/staging/stg_*.sql` | Clean `raw` → snake_case |
| `models/marts/fct_lesson_engagement.sql` | Starts, finishes, **finish_rate**, claps, highlights per lesson |
| `models/staging/_sources.yml` | Declares `raw` as a dbt source |

`finish_rate = finishes / starts` lives in git in the mart file — that is the reviewed definition.
