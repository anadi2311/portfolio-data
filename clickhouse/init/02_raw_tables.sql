-- Stage 4: durable raw tables (MergeTree family).
-- Kafka engine tables are queues; these are the warehouse copy you query.
--
-- ReplacingMergeTree(_ingested_at): if the same primary key arrives twice
-- (at-least-once delivery from Kafka), the later ingest wins after merges.
-- Dedup is eventual — FINAL or OPTIMIZE when you need a clean read in the lab.

CREATE TABLE IF NOT EXISTS raw.lesson_start
(
    lessonSlug String,
    visitorId String,
    createdAt DateTime64(3, 'UTC'),
    op LowCardinality(String),
    _ingested_at DateTime64(3, 'UTC') DEFAULT now64(3)
)
ENGINE = ReplacingMergeTree(_ingested_at)
ORDER BY (lessonSlug, visitorId);

CREATE TABLE IF NOT EXISTS raw.lesson_finish
(
    lessonSlug String,
    visitorId String,
    createdAt DateTime64(3, 'UTC'),
    op LowCardinality(String),
    _ingested_at DateTime64(3, 'UTC') DEFAULT now64(3)
)
ENGINE = ReplacingMergeTree(_ingested_at)
ORDER BY (lessonSlug, visitorId);

CREATE TABLE IF NOT EXISTS raw.lesson_reaction
(
    lessonSlug String,
    visitorId String,
    createdAt DateTime64(3, 'UTC'),
    op LowCardinality(String),
    _ingested_at DateTime64(3, 'UTC') DEFAULT now64(3)
)
ENGINE = ReplacingMergeTree(_ingested_at)
ORDER BY (lessonSlug, visitorId);

CREATE TABLE IF NOT EXISTS raw.lesson_visit
(
    lessonSlug String,
    visitorId String,
    day String,
    createdAt DateTime64(3, 'UTC'),
    op LowCardinality(String),
    _ingested_at DateTime64(3, 'UTC') DEFAULT now64(3)
)
ENGINE = ReplacingMergeTree(_ingested_at)
ORDER BY (lessonSlug, visitorId, day);

CREATE TABLE IF NOT EXISTS raw.highlight
(
    id String,
    userId String,
    lessonSlug String,
    headingId Nullable(String),
    quote String,
    note Nullable(String),
    startOffset Nullable(Int32),
    endOffset Nullable(Int32),
    createdAt DateTime64(3, 'UTC'),
    op LowCardinality(String),
    _ingested_at DateTime64(3, 'UTC') DEFAULT now64(3)
)
ENGINE = ReplacingMergeTree(_ingested_at)
ORDER BY (id);
