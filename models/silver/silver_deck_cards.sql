{# Uma linha por carta de cada baralho (jogador × batalha). Custo e raridade não vêm do battlelog nesta camada (ver #17). #}
{{ config(location=env_var('WAREHOUSE_ROOT', './_local') ~ '/silver/deck_cards/dt=' ~ var('dt') ~ '/hr=' ~ var('hr') ~ '/cartas.parquet') }}

with lados as (
    select battle_id, 'team' as side, p.posicao as position, team[p.posicao] as player
    from {{ ref('stg_battlelog') }}, unnest(range(1, len(team) + 1)) as p(posicao)
    union all
    select battle_id, 'opponent', p.posicao, opponent[p.posicao]
    from {{ ref('stg_battlelog') }}, unnest(range(1, len(opponent) + 1)) as p(posicao)
)

select
    battle_id,
    {{ normalizar_tag('player.tag') }} as player_tag,
    side,
    c.carta.id as card_id,
    c.carta.name as card_name,
    c.carta.level as card_level,
    c.carta.evolutionLevel as evolution_level
from lados, unnest(coalesce(player.cards, [])) as c(carta)
where player.tag is not null
