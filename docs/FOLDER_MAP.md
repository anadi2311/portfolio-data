# How folders link (beginner map)

```text
docs/NEON.md          ← what must be true on Neon before anything runs
     ↓
.debezium/            ← how Debezium reads the publication (connector JSON)
     ↓
compose/              ← starts Kafka + Debezium + ClickHouse + Superset together
     ↓
clickhouse/init/      ← raw tables that receive CDC rows
     ↓
dbt/models/           ← reshape raw → charts (finish rate, etc.)
     ↓
Superset (Compose)    ← humans look at marts

Portfolio app         ← only writes Neon; never imports this repo at runtime
```

Walk these paths in order when learning the specimen. YAML details land when Compose is added.
