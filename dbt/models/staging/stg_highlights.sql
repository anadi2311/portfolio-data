{{ config(materialized='view') }}

select
    id,
    userId as user_id,
    lessonSlug as lesson_slug,
    headingId as heading_id,
    quote,
    note,
    startOffset as start_offset,
    endOffset as end_offset,
    createdAt as created_at,
    op
from {{ source('raw', 'highlight') }}
final
where op in ('c', 'r', 'u')
