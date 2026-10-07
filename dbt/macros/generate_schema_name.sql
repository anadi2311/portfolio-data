{% macro generate_schema_name(custom_schema_name, node) -%}
    {#- Use custom schema as the ClickHouse database name (staging / marts). -#}
    {%- if custom_schema_name is none -%}
        {{ target.schema }}
    {%- else -%}
        {{ custom_schema_name | trim }}
    {%- endif -%}
{%- endmacro %}
