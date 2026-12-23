{#
  MODELO DE PROVA (substituir pelo modelo real da silver): comprova, dentro do dbt, a leitura do bronze
  (JSON gzip no GCS) e a gravação de Parquet no bucket do warehouse. Uma linha por batalha de cada consulta.
  Não imprime nem seleciona nome de jogador. Rodar: dbt run --select silver_fumaca --vars '{dt: "AAAA-MM-DD", hr: "HH"}'
#}
{{ config(
    materialized='external',
    format='parquet',
    location=env_var('WAREHOUSE_ROOT', './_local') ~ '/_teste/silver_fumaca.parquet'
) }}

select
    dt,
    hr,
    tag as player_tag,
    battleTime as battle_time,
    type as battle_type,
    gameMode.id as game_mode_id,
    arena.id as arena_id,
    len(team) as team_size,
    team[1].crowns as team_crowns,
    opponent[1].crowns as opponent_crowns
from {{ source('bronze', 'battlelog') }}
