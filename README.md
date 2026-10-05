# portfolio-data

Analytics specimen for the Learn portfolio product.

**Product ledger** lives in the Portfolio Next.js app (Neon Postgres).  
**This repo** follows that ledger via CDC and builds author analytics.

```text
Neon (WAL) → Debezium → Kafka/Redpanda → ClickHouse → dbt → Apache Superset
```

Classroom: [Data, databases, and pipelines](https://github.com/anadi2311/Portfolio) lesson  
`/learn/engineering/data-and-databases` (local: Portfolio repo).

## Layout

| Path | Job |
|------|-----|
| `compose/` | Docker Compose for the lab stack (added next stages) |
| `debezium/` | Connector config (publication, slot, tables) |
| `clickhouse/` | DDL for raw tables and optional matviews |
| `dbt/` | SQL models: raw → staging → marts |
| `docs/` | Runbooks (Neon checklist, lag, scale-to-zero) |
| `scripts/` | Smoke checks |

## Secrets

Copy `.env.example` → `.env` and set `DATABASE_CDC_URL` (direct Neon URL).  
Do not commit `.env`.

## Status

Skeleton only. Compose and deploy (Helm / Argo CD) come in later stages.
