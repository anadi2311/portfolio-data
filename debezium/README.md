# Debezium

Compose starts the **Connect worker** (`portfolio-connect` on `:8083`).  
Register **`postgres-connector.json`** with `scripts/register-connector.sh`.

| File | Job |
|------|-----|
| `postgres-connector.json` | Connector config template (`${CDC_*}` filled from `.env` at register time) |

Secrets never live in this JSON on disk after commit — only placeholders. The register script substitutes `DATABASE_CDC_URL` and POSTs to Connect.

**Classroom (fields, envelope, failures):** Portfolio `/learn/engineering/data-and-databases` → Specimen: author analytics via CDC.
