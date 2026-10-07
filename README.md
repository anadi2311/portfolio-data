# portfolio-data

Analytics specimen for the Learn portfolio product.

**Product ledger** lives in the Portfolio Next.js app (Neon Postgres).  
**This repo** follows that ledger via CDC and builds author analytics.

```text
Neon (WAL) → Debezium → Kafka/Redpanda → ClickHouse → dbt → Apache Superset
                                                      ↑
                                         Airflow (hourly, pausable; stop when idle)
```

**Classroom:** Portfolio lesson `/learn/engineering/data-and-databases` (specimen CDC + runners + Superset / query craft). This README is the operator map only.

## Layout

| Path | Job |
|------|-----|
| `compose/` | Docker Compose lab (Redpanda + Connect + ClickHouse + Airflow + Superset) |
| `airflow/` | Dockerfile + DAG `portfolio_dbt_hourly` |
| `superset/` | Dockerfile + config + SQL Lab starters |
| `debezium/` | Postgres connector config |
| `clickhouse/init/` | Raw tables + Kafka ingest SQL |
| `dbt/` | SQL models: raw → staging → marts |
| `scripts/` | Smoke, register, apply DDL, `run-dbt.sh`, `bootstrap-superset.sh` |

## Secrets

Copy `.env.example` → `.env`. Set `DATABASE_CDC_URL` (Neon **direct**, no `-pooler`).  
Set `AIRFLOW_FERNET_KEY` for Airflow and `SUPERSET_SECRET_KEY` for Superset. ClickHouse lab password must match `clickhouse/users.d/`. Do not commit `.env`.

## Status / prove

| Stage | Prove |
|-------|--------|
| 3 Compose | `scripts/smoke-compose.sh` |
| 4 Connector → raw | `apply-clickhouse-ddl.sh` + `register-connector.sh` + `smoke-cdc.sh` |
| 5 dbt marts | `scripts/run-dbt.sh run` / `test`, or Airflow tasks |
| 6 Airflow runner | http://localhost:8088 — DAG starts **paused**; Unpause → Trigger → Pause; **stop when idle** |
| 7 Superset BI | http://localhost:8089 — `bootstrap-superset.sh` → chart `marts.fct_lesson_engagement` |
| Later | public-repo Actions for `dbt test` (not local CH); Helm / Argo |

## Quick start

```bash
cp -n .env.example .env   # then set DATABASE_CDC_URL + AIRFLOW_FERNET_KEY + SUPERSET_SECRET_KEY
cd compose && docker compose --env-file ../.env up -d
../scripts/smoke-compose.sh
../scripts/apply-clickhouse-ddl.sh
../scripts/register-connector.sh
../scripts/smoke-cdc.sh
../scripts/run-dbt.sh run
../scripts/run-dbt.sh test
# Optional runner: http://localhost:8088 (defaults airflow / airflow)
# BI: http://localhost:8089 (defaults admin / admin)
../scripts/bootstrap-superset.sh
# Free RAM after marts exist:
# docker compose --env-file ../.env stop airflow-webserver airflow-scheduler airflow-postgres
```
