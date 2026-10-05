# Neon checklist (publisher)

1. Logical replication enabled (`SHOW wal_level;` → `logical`).
2. Publication `portfolio_cdc` includes: `lesson_start`, `lesson_finish`, `lesson_reaction`, `lesson_visit`, `highlight`.
3. Debezium uses **direct** host (`DATABASE_CDC_URL`), not `-pooler`.
4. Role has `REPLICATION`.
5. While Debezium is connected, compute may not scale to zero. Stop the lab when idle if you care about cost.
6. Inactive slots ~40h may be dropped — recreate and resnapshot if needed.
