# ClickHouse init

SQL here mounts into the container at `/docker-entrypoint-initdb.d` and runs **once** when the data volume is first created.

| File | Job |
|------|-----|
| `01_databases.sql` | `CREATE DATABASE raw` |
| `02_raw_tables.sql` | Durable `ReplacingMergeTree` copies |
| `03_kafka_ingest.sql` | Kafka engine tables + materialized views |

If the volume already existed, init will **not** re-run. Apply manually:

```bash
../scripts/apply-clickhouse-ddl.sh
```

**Classroom (raw land, Kafka engine, MV):** Portfolio `/learn/engineering/data-and-databases` → Specimen: author analytics via CDC.
