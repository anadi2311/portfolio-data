{{ config(materialized='view') }}

-- Staging: rename to snake_case; FINAL for ReplacingMergeTree dedupe.
select
    lessonSlug as lesson_slug,
    visitorId as visitor_id,
    createdAt as created_at,
    op
from {{ source('raw', 'lesson_start') }}
final
where op in ('c', 'r', 'u')
