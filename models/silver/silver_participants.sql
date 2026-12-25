{#
  Uma linha por jogador em cada batalha (os dois lados). Sem nome de jogador: o warehouse só precisa da tag, e o
  nome é dado pessoal sem uso nas perguntas da #17. `deck_key` é o baralho ordenado pelo id da carta (chave estável).
  `result` segue a ingestão: pelas coroas do jogador contra as do PRIMEIRO adversário (em 2 contra 2 vale o lado).
#}
{{ config(location=env_var('WAREHOUSE_ROOT', './_local') ~ '/silver/participants/dt=' ~ var('dt') ~ '/hr=' ~ var('hr') ~ '/participantes.parquet') }}

with lados as (
    select battle_id, battle_time, 'team' as side, p.posicao as position, team[p.posicao] as player,
           opponent[1].crowns as other_side_crowns
    from {{ ref('stg_battlelog') }}, unnest(range(1, len(team) + 1)) as p(posicao)
    union all
    select battle_id, battle_time, 'opponent', p.posicao, opponent[p.posicao],
           team[1].crowns
    from {{ ref('stg_battlelog') }}, unnest(range(1, len(opponent) + 1)) as p(posicao)
)

select
    battle_id,
    battle_time,
    side,
    position,
    {{ normalizar_tag('player.tag') }} as player_tag,
    player.startingTrophies as starting_trophies,
    player.trophyChange as trophy_change,
    player.crowns as crowns,
    case
        when player.crowns is null or other_side_crowns is null then null
        when player.crowns > other_side_crowns then 'win'
        when player.crowns < other_side_crowns then 'loss'
        else 'draw'
    end as result,
    player.elixirLeaked as elixir_leaked,
    player.kingTowerHitPoints as king_tower_hit_points,
    player.princessTowersHitPoints as princess_towers_hit_points,
    len(coalesce(player.cards, [])) as deck_size,
    array_to_string(list_transform(list_sort(list_transform(coalesce(player.cards, []), lambda c: c.id)), lambda i: cast(i as varchar)), ';') as deck_key
from lados
where player.tag is not null
