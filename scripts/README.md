# Smoke / apply scripts

| Script | Stage | What it proves / does |
|--------|-------|------------------------|
| `smoke-compose.sh` | 3 | Redpanda healthy, Connect REST up, ClickHouse pings |
| `apply-clickhouse-ddl.sh` | 4 | Creates `raw.*` tables + Kafka ingest MVs |
| `register-connector.sh` | 4 | Registers Debezium against Neon (`DATABASE_CDC_URL`) |
| `smoke-cdc.sh` | 4 | Connector RUNNING, CDC topics exist, raw tables queryable |
| `reinstall-docker-desktop.sh` | ops | Mac Docker wipe/reinstall (run in Terminal.app) |

```bash
# Stage 3
./scripts/smoke-compose.sh

# Stage 4
./scripts/apply-clickhouse-ddl.sh
./scripts/register-connector.sh
./scripts/smoke-cdc.sh
```
