-- Lab SQL for Superset SQL Lab (database: ClickHouse marts).
-- Prefer marts for author metrics. Use raw only to debug CDC.

-- Author scoreboard (what the chart should show)
SELECT
    lesson_slug,
    starts,
    finishes,
    finish_rate,
    claps,
    highlights
FROM marts.fct_lesson_engagement
ORDER BY finish_rate DESC NULLS LAST;

-- Cheap: only columns you need (column store reads those granules)
SELECT lesson_slug, finish_rate
FROM marts.fct_lesson_engagement
WHERE starts >= 1;

-- Anti-pattern on ClickHouse: SELECT * on a wide raw table for a dashboard
-- SELECT * FROM raw.lesson_starts;  -- fine for debug; not for BI refresh every 30s

-- Postgres vs ClickHouse reminder (run on Neon, not here):
--   Postgres wants an index for WHERE visitor_id = $1 on the product path.
--   ClickHouse wants ORDER BY / primary key aligned with your common filters
--   and pre-aggregated marts so the BI tool does not re-scan raw events.
