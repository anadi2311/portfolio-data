# portfolio-data

Analytics and change data capture (CDC) specimen for [https://anadi.space](https://anadi.space).

**Product ledger** lives in the `Portfolio` Next.js app (Neon Postgres).  
**This repo** reads that ledger's write-ahead log (WAL) via CDC and builds author analytics locally with Docker Compose without adding double-writes to the web app.

```text
Neon (WAL) -> Debezium -> Kafka/Redpanda -> ClickHouse -> dbt -> Apache Superset
                                                       ^
                                          Airflow (hourly, pausable; stop when idle)
```

## Companion lessons on `anadi.space`

- [Chapter 8: Data, databases, and pipelines](https://anadi.space/learn/engineering/data-and-databases) (Postgres + Redis vs ClickHouse, CDC, Debezium, Redpanda, dbt marts)
- [Chapter 9: Orchestration and BI](https://anadi.space/learn/engineering/data-orchestration-and-bi) (Airflow DAG `portfolio_dbt_hourly`, Apache Superset, facts/dimensions, chart craft)

## Layout

| Path | Job |
|------|-----|
| `compose/` | Local Docker Compose lab (Redpanda + Connect + ClickHouse + Airflow + Superset) |
| `airflow/` | Dockerfile + DAG `portfolio_dbt_hourly` |
| `superset/` | Dockerfile + config + SQL Lab starters |
| `debezium/` | Postgres connector config |
| `clickhouse/init/` | Raw tables + Kafka ingest SQL |
| `dbt/` | SQL models: raw -> staging -> marts |
| `scripts/` | Smoke, register, apply DDL, `run-dbt.sh`, `bootstrap-superset.sh` |

## Secrets (your own Neon database)

Copy `.env.example` to `.env`. Set `DATABASE_CDC_URL` to your own Neon **direct** connection string (no `-pooler` suffix).  
Set `AIRFLOW_FERNET_KEY` for Airflow and `SUPERSET_SECRET_KEY` for Superset. ClickHouse lab password must match `clickhouse/users.d/`. Never commit `.env`.

## Lab stages & verification (local Docker Desktop)

| Stage | Verification |
|-------|--------------|
| Compose network | `scripts/smoke-compose.sh` |
| Connector -> raw | `apply-clickhouse-ddl.sh` + `register-connector.sh` + `smoke-cdc.sh` |
| dbt marts | `scripts/run-dbt.sh run` and `scripts/run-dbt.sh test` |
| Airflow runner | Local UI at `http://localhost:8088` (DAG starts **paused**; Unpause -> Trigger -> Pause; stop when idle) |
| Superset BI | Local UI at `http://localhost:8089` (`bootstrap-superset.sh` -> chart `marts.fct_lesson_engagement`) |

## Quick start (on your machine)

```bash
cp -n .env.example .env   # set DATABASE_CDC_URL + AIRFLOW_FERNET_KEY + SUPERSET_SECRET_KEY
cd compose && docker compose --env-file ../.env up -d
../scripts/smoke-compose.sh
../scripts/apply-clickhouse-ddl.sh
../scripts/register-connector.sh
../scripts/smoke-cdc.sh
../scripts/run-dbt.sh run
../scripts/run-dbt.sh test
# Local Airflow UI: http://localhost:8088 (defaults airflow / airflow)
# Local Superset UI: http://localhost:8089 (defaults admin / admin)
../scripts/bootstrap-superset.sh
# Free RAM after marts exist:
# docker compose --env-file ../.env stop airflow-webserver airflow-scheduler airflow-postgres
```
