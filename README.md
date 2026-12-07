# portfolio-data

A local change data capture (CDC) and analytics lab for [anadi.space](https://anadi.space). It streams the site's Postgres changes into ClickHouse, models them with dbt, schedules the models with Airflow, and charts them in Superset, all in Docker Compose on your laptop.

The web app writes each event once, to Postgres. This repo reads Postgres's write-ahead log (WAL) instead of adding a second write path to the app, which is the point the data lessons make.

```text
Neon Postgres (WAL) ─► Debezium ─► Redpanda (Kafka API) ─► ClickHouse ─► dbt ─► Superset
                                                                      ▲
                                                     Airflow, hourly (starts paused)
```

## Components

| Component | Role | Local URL |
|---|---|---|
| Debezium on Kafka Connect | Reads the WAL through a logical replication slot | `localhost:8083` (REST) |
| Redpanda | Kafka-compatible event bus | `localhost:19092` |
| ClickHouse | Analytics store; raw tables fed from Kafka topics | `localhost:8123` |
| dbt | SQL models: raw → staging → marts | CLI |
| Apache Airflow | Runs dbt hourly (DAG `portfolio_dbt_hourly`) | [localhost:8088](http://localhost:8088) |
| Apache Superset | Charts on `marts.fct_lesson_engagement` | [localhost:8089](http://localhost:8089) |

## Prerequisites

- Docker Desktop with generous memory: the full lab runs 10 containers (you can stop Airflow once the marts exist)
- Python 3 (used by the helper scripts)
- A Postgres database with logical replication enabled. Neon works well: use its **direct** connection string, not the `-pooler` one, because logical replication needs a long-lived connection. The [portfolio](https://github.com/anadi2311/portfolio) app's schema provides the tables.

## Quick start

```bash
cp -n .env.example .env
# Set DATABASE_CDC_URL, AIRFLOW_FERNET_KEY and SUPERSET_SECRET_KEY in .env

cd compose && docker compose --env-file ../.env up -d
../scripts/smoke-compose.sh          # Redpanda, Connect and ClickHouse are healthy
../scripts/apply-clickhouse-ddl.sh   # raw tables and Kafka ingest
../scripts/register-connector.sh     # start CDC from Postgres
../scripts/smoke-cdc.sh              # rows arrive in ClickHouse
../scripts/run-dbt.sh run
../scripts/run-dbt.sh test
../scripts/bootstrap-superset.sh     # creates the engagement chart
```

The Airflow DAG starts paused: unpause it, trigger a run, then pause it again. Airflow and Superset sign in with the lab defaults from `.env.example` (`airflow` / `airflow`, `admin` / `admin`).

To free memory once the marts exist:

```bash
docker compose --env-file ../.env stop airflow-webserver airflow-scheduler airflow-postgres
```

## Stages and checks

| Stage | Check |
|---|---|
| Compose network | `scripts/smoke-compose.sh` |
| Connector → raw tables | `apply-clickhouse-ddl.sh`, `register-connector.sh`, then `smoke-cdc.sh` |
| dbt marts | `scripts/run-dbt.sh run` and `scripts/run-dbt.sh test` |
| Airflow | DAG `portfolio_dbt_hourly` runs green in the UI |
| Superset | `bootstrap-superset.sh` creates the chart on `marts.fct_lesson_engagement` |

## Project structure

| Path | Contents |
|---|---|
| [`compose/`](compose) | Docker Compose for the whole lab |
| [`debezium/`](debezium) | Postgres connector config (filled in by `register-connector.sh`) |
| [`clickhouse/`](clickhouse) | Raw tables, Kafka ingest SQL, lab user config |
| [`dbt/`](dbt) | Models in `raw/`, `staging/` and `marts/` |
| [`airflow/`](airflow) | Image and the `portfolio_dbt_hourly` DAG |
| [`superset/`](superset) | Image, config and SQL Lab starters |
| [`scripts/`](scripts) | Smoke tests, connector registration, DDL, dbt and Superset helpers |

## Security

This is a local lab, and it is configured to stay local.

- **Every port is published on `127.0.0.1` only.** Keep it that way. Kafka Connect returns connector configs, including the database password, to anyone who can reach port 8083, and the UIs use lab default logins.
- **Use a dedicated database role** with only the `REPLICATION` privilege for `DATABASE_CDC_URL`, not your app's owner role.
- **Never commit `.env`.** It is ignored by git.
- **Clean up when you are done.** A replication slot left behind keeps holding WAL on your database, and storage grows. Pausing the connector does not release it:

  ```bash
  curl -X DELETE http://localhost:8083/connectors/portfolio-neon
  # then, in your Postgres SQL editor:
  # SELECT pg_drop_replication_slot('debezium_portfolio');
  ```

To report a vulnerability, email [anadi.pandharkar5@gmail.com](mailto:anadi.pandharkar5@gmail.com).

## Companion lessons

- [Data, databases, and pipelines](https://anadi.space/learn/engineering/data-and-databases): Postgres versus ClickHouse, CDC, Debezium, Redpanda, dbt marts
- [Orchestration and BI](https://anadi.space/learn/engineering/data-orchestration-and-bi): Airflow, Superset, facts and dimensions, chart craft

## Related repositories

| Repository | Contents |
|---|---|
| [portfolio](https://github.com/anadi2311/portfolio) | The Next.js app and all 28 lessons |
| [portfolio-infra](https://github.com/anadi2311/portfolio-infra) | Terraform, Helm and Grafana dashboards, kept as teaching material |

## License

[MIT](LICENSE)
