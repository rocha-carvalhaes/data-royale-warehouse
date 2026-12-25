{# Mesma regra de `tags.normalize_tag` da ingestão: maiúsculas, sem espaços, sempre com '#' no início. #}
{% macro normalizar_tag(expressao) -%}
    case when {{ expressao }} is null or trim({{ expressao }}) = '' then null
         else '#' || ltrim(upper(trim({{ expressao }})), '#') end
{%- endmacro %}
