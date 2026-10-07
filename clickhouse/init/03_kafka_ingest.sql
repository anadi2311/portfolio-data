-- Stage 4: Kafka → ClickHouse ingest for Debezium JSON envelopes.
--
-- Each pair:
--   raw.kafka_*     ENGINE = Kafka   (reads the topic; not durable storage)
--   raw.mv_*        MATERIALIZED VIEW  (parses envelope → inserts into raw.*)
--
-- Topic names match Debezium: {topic.prefix}.{schema}.{table}
--   topic.prefix = portfolio  →  portfolio.public.lesson_finish
--
-- Broker list uses the Compose service DNS name (redpanda:9092), not localhost.
-- Host tools use localhost:19092; containers talk on the lab network.

-- ---------------------------------------------------------------------------
-- lesson_start
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS raw.kafka_lesson_start
(
    raw String
)
ENGINE = Kafka
SETTINGS
    kafka_broker_list = 'redpanda:9092',
    kafka_topic_list = 'portfolio.public.lesson_start',
    kafka_group_name = 'ch_raw_lesson_start',
    kafka_format = 'JSONAsString',
    kafka_num_consumers = 1;

CREATE MATERIALIZED VIEW IF NOT EXISTS raw.mv_lesson_start TO raw.lesson_start AS
SELECT
    JSONExtractString(after, 'lessonSlug') AS lessonSlug,
    JSONExtractString(after, 'visitorId') AS visitorId,
    coalesce(
        fromUnixTimestamp64Milli(JSONExtractInt(after, 'createdAt')),
        parseDateTime64BestEffortOrZero(JSONExtractString(after, 'createdAt'))
    ) AS createdAt,
    JSONExtractString(raw, 'op') AS op,
    now64(3) AS _ingested_at
FROM
(
    SELECT
        raw,
        JSONExtractRaw(raw, 'after') AS after
    FROM raw.kafka_lesson_start
)
WHERE JSONExtractString(raw, 'op') IN ('c', 'r', 'u')
  AND after != ''
  AND after != 'null';

-- ---------------------------------------------------------------------------
-- lesson_finish
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS raw.kafka_lesson_finish
(
    raw String
)
ENGINE = Kafka
SETTINGS
    kafka_broker_list = 'redpanda:9092',
    kafka_topic_list = 'portfolio.public.lesson_finish',
    kafka_group_name = 'ch_raw_lesson_finish',
    kafka_format = 'JSONAsString',
    kafka_num_consumers = 1;

CREATE MATERIALIZED VIEW IF NOT EXISTS raw.mv_lesson_finish TO raw.lesson_finish AS
SELECT
    JSONExtractString(after, 'lessonSlug') AS lessonSlug,
    JSONExtractString(after, 'visitorId') AS visitorId,
    coalesce(
        fromUnixTimestamp64Milli(JSONExtractInt(after, 'createdAt')),
        parseDateTime64BestEffortOrZero(JSONExtractString(after, 'createdAt'))
    ) AS createdAt,
    JSONExtractString(raw, 'op') AS op,
    now64(3) AS _ingested_at
FROM
(
    SELECT
        raw,
        JSONExtractRaw(raw, 'after') AS after
    FROM raw.kafka_lesson_finish
)
WHERE JSONExtractString(raw, 'op') IN ('c', 'r', 'u')
  AND after != ''
  AND after != 'null';

-- ---------------------------------------------------------------------------
-- lesson_reaction (clap ledger)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS raw.kafka_lesson_reaction
(
    raw String
)
ENGINE = Kafka
SETTINGS
    kafka_broker_list = 'redpanda:9092',
    kafka_topic_list = 'portfolio.public.lesson_reaction',
    kafka_group_name = 'ch_raw_lesson_reaction',
    kafka_format = 'JSONAsString',
    kafka_num_consumers = 1;

CREATE MATERIALIZED VIEW IF NOT EXISTS raw.mv_lesson_reaction TO raw.lesson_reaction AS
SELECT
    JSONExtractString(after, 'lessonSlug') AS lessonSlug,
    JSONExtractString(after, 'visitorId') AS visitorId,
    coalesce(
        fromUnixTimestamp64Milli(JSONExtractInt(after, 'createdAt')),
        parseDateTime64BestEffortOrZero(JSONExtractString(after, 'createdAt'))
    ) AS createdAt,
    JSONExtractString(raw, 'op') AS op,
    now64(3) AS _ingested_at
FROM
(
    SELECT
        raw,
        JSONExtractRaw(raw, 'after') AS after
    FROM raw.kafka_lesson_reaction
)
WHERE JSONExtractString(raw, 'op') IN ('c', 'r', 'u')
  AND after != ''
  AND after != 'null';

-- ---------------------------------------------------------------------------
-- lesson_visit
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS raw.kafka_lesson_visit
(
    raw String
)
ENGINE = Kafka
SETTINGS
    kafka_broker_list = 'redpanda:9092',
    kafka_topic_list = 'portfolio.public.lesson_visit',
    kafka_group_name = 'ch_raw_lesson_visit',
    kafka_format = 'JSONAsString',
    kafka_num_consumers = 1;

CREATE MATERIALIZED VIEW IF NOT EXISTS raw.mv_lesson_visit TO raw.lesson_visit AS
SELECT
    JSONExtractString(after, 'lessonSlug') AS lessonSlug,
    JSONExtractString(after, 'visitorId') AS visitorId,
    JSONExtractString(after, 'day') AS day,
    coalesce(
        fromUnixTimestamp64Milli(JSONExtractInt(after, 'createdAt')),
        parseDateTime64BestEffortOrZero(JSONExtractString(after, 'createdAt'))
    ) AS createdAt,
    JSONExtractString(raw, 'op') AS op,
    now64(3) AS _ingested_at
FROM
(
    SELECT
        raw,
        JSONExtractRaw(raw, 'after') AS after
    FROM raw.kafka_lesson_visit
)
WHERE JSONExtractString(raw, 'op') IN ('c', 'r', 'u')
  AND after != ''
  AND after != 'null';

-- ---------------------------------------------------------------------------
-- highlight
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS raw.kafka_highlight
(
    raw String
)
ENGINE = Kafka
SETTINGS
    kafka_broker_list = 'redpanda:9092',
    kafka_topic_list = 'portfolio.public.highlight',
    kafka_group_name = 'ch_raw_highlight',
    kafka_format = 'JSONAsString',
    kafka_num_consumers = 1;

CREATE MATERIALIZED VIEW IF NOT EXISTS raw.mv_highlight TO raw.highlight AS
SELECT
    JSONExtractString(after, 'id') AS id,
    JSONExtractString(after, 'userId') AS userId,
    JSONExtractString(after, 'lessonSlug') AS lessonSlug,
    nullIf(JSONExtractString(after, 'headingId'), '') AS headingId,
    JSONExtractString(after, 'quote') AS quote,
    nullIf(JSONExtractString(after, 'note'), '') AS note,
    toInt32OrNull(JSONExtractString(after, 'startOffset')) AS startOffset,
    toInt32OrNull(JSONExtractString(after, 'endOffset')) AS endOffset,
    coalesce(
        fromUnixTimestamp64Milli(JSONExtractInt(after, 'createdAt')),
        parseDateTime64BestEffortOrZero(JSONExtractString(after, 'createdAt'))
    ) AS createdAt,
    JSONExtractString(raw, 'op') AS op,
    now64(3) AS _ingested_at
FROM
(
    SELECT
        raw,
        JSONExtractRaw(raw, 'after') AS after
    FROM raw.kafka_highlight
)
WHERE JSONExtractString(raw, 'op') IN ('c', 'r', 'u')
  AND after != ''
  AND after != 'null';
