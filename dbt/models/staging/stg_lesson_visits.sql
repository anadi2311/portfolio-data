{{ config(materialized='view') }}

select
    lessonSlug as lesson_slug,
    visitorId as visitor_id,
    day,
    createdAt as created_at,
    op
from {{ source('raw', 'lesson_visit') }}
final
where op in ('c', 'r', 'u')
