# Compose lab

Brings up the processes the CDC + dbt + BI path needs on a laptop:

| Service | Container | Host port | Job |
|---------|-----------|-----------|-----|
| Redpanda | `portfolio-redpanda` | `19092` (Kafka) | Ordered log (Kafka-compatible bus) |
| Debezium Connect | `portfolio-connect` | `8083` | Worker that runs the Postgres connector |
| ClickHouse | `portfolio-clickhouse` | `8123` (HTTP) | Analytics store for raw / mart tables |
| Airflow web | `portfolio-airflow-web` | `8088` | UI for DAG `portfolio_dbt_hourly` (starts paused) |
| Airflow scheduler | `portfolio-airflow-scheduler` | (internal) | Fires the DAG on the hour when unpaused |
| Superset | `portfolio-superset` | `8089` | BI charts on `marts.*` (not Grafana) |
| Superset DB / Redis | `portfolio-superset-db` / `…-redis` | (internal) | Superset metadata + cache |

**Classroom:** `/learn/engineering/data-and-databases` (specimen + runners + Superset).

**RAM tip:** After marts exist, stop Airflow (`docker compose stop airflow-webserver airflow-scheduler airflow-postgres`). Superset still reads ClickHouse.

## Why Compose here (and not in Portfolio)

The Next app owns the **ledger** (Neon). This repo owns the **followers**. Mixing Kafka clients into the clap handler would double-write and couple product latency to the bus. Compose is the classroom control plane until you later promote the same shapes to Helm/Argo.

## Run

```bash
# From portfolio-data/ (repo root)
cp -n .env.example .env

cd compose
docker compose --env-file ../.env up -d
docker compose ps
../scripts/smoke-compose.sh
../scripts/bootstrap-superset.sh   # after ClickHouse has marts
```

Stop (keeps volumes):

```bash
docker compose --env-file ../.env down
```

Wipe lab data (topics + CH disks + Airflow/Superset metadata):

```bash
docker compose --env-file ../.env down -v
```

## Quick mental model

```text
Neon (not started by Compose)
   │  WAL — Debezium after register-connector.sh
   ▼
Debezium Connect (:8083)  ──produce──►  Redpanda (:19092)
                                          │
                                          ▼
                                       ClickHouse (:8123)
                                          ▲
                    Airflow dbt (:8088)   │   Superset BI (:8089)
                    (optional; stop idle) │   charts marts
```
