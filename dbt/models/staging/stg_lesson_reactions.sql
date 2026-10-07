{{ config(materialized='view') }}

select
    lessonSlug as lesson_slug,
    visitorId as visitor_id,
    createdAt as created_at,
    op
from {{ source('raw', 'lesson_reaction') }}
final
where op in ('c', 'r', 'u')
