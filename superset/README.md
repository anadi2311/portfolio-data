# Superset (lab BI)

Apache Superset for author charts on ClickHouse **marts**.

- UI: http://localhost:8089 (defaults `admin` / `admin` from `.env`)
- Driver: `clickhouse-connect` (baked in `Dockerfile`)
- Database URI (inside Compose): `clickhousedb://…@clickhouse:8123/marts`
- Seed dataset: `../scripts/bootstrap-superset.sh`
- SQL Lab starters: `sql/author_engagement.sql`

Classroom: Portfolio `/learn/engineering/data-and-databases` → **Apache Superset and query craft**.

Not Grafana. Grafana is ops in the Portfolio observability lesson.
