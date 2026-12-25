{# Uma linha por batalha, sem ponto de vista de jogador (os dois lados estão em silver_participants). #}
{{ config(location=env_var('WAREHOUSE_ROOT', './_local') ~ '/silver/battles/dt=' ~ var('dt') ~ '/hr=' ~ var('hr') ~ '/batalhas.parquet') }}

select
    battle_id,
    battle_time,
    cast(battle_time as date) as battle_date,
    battle_type,
    game_mode_id,
    game_mode_name,
    arena_id,
    arena_name,
    is_ladder_tournament,
    deck_selection,
    league_number,
    len(team) as team_size,
    len(opponent) as opponent_size,
    team[1].crowns as team_crowns,
    opponent[1].crowns as opponent_crowns,
    case
        when team[1].crowns is null or opponent[1].crowns is null then null
        when team[1].crowns > opponent[1].crowns then 'team'
        when team[1].crowns < opponent[1].crowns then 'opponent'
        else 'draw'
    end as winner_side,
    dt as bronze_dt,
    hr as bronze_hr
from {{ ref('stg_battlelog') }}
