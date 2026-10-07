{{ config(materialized='table') }}

-- Mart: one row per lesson. finish_rate = finishes / starts (null if no starts).
-- This file is the reviewed definition of "finish rate" for author charts.

with starts as (
    select
        lesson_slug,
        count() as starts
    from {{ ref('stg_lesson_starts') }}
    group by lesson_slug
),

finishes as (
    select
        lesson_slug,
        count() as finishes
    from {{ ref('stg_lesson_finishes') }}
    group by lesson_slug
),

claps as (
    select
        lesson_slug,
        count() as claps
    from {{ ref('stg_lesson_reactions') }}
    group by lesson_slug
),

highlights as (
    select
        lesson_slug,
        count() as highlights
    from {{ ref('stg_highlights') }}
    group by lesson_slug
)

select
    s.lesson_slug as lesson_slug,
    s.starts as starts,
    coalesce(f.finishes, 0) as finishes,
    if(s.starts = 0, null, coalesce(f.finishes, 0) / s.starts) as finish_rate,
    coalesce(c.claps, 0) as claps,
    coalesce(h.highlights, 0) as highlights
from starts as s
left join finishes as f on s.lesson_slug = f.lesson_slug
left join claps as c on s.lesson_slug = c.lesson_slug
left join highlights as h on s.lesson_slug = h.lesson_slug
