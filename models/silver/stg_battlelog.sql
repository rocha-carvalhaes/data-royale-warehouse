{#
  Batalhas únicas de UMA partição do bronze (vars `dt` e `hr`), com a chave `battle_id`.
  A API devolve as últimas batalhas a cada consulta, então a mesma batalha aparece em vários objetos e no log dos
  dois lados: aqui ela fica uma vez só (a deduplicação ENTRE partições é do gold ou da leitura, ver docs/silver.md).

  `battle_id`: SHA-256 (16 primeiros caracteres hexadecimais) de `batalha|battleTime|<tags ordenadas>`. É a regra da
  ingestão SEM o segredo do HMAC: o warehouse é público no código e não pode ter o segredo (decisão em aberto no
  docs/estado.md). Por isso o id daqui NÃO é igual ao do CSV público; o teste de contrato compara o conjunto de batalhas.
#}
{{ config(materialized='ephemeral') }}

with bruto as (
    select
        dt,
        hr,
        tag as source_player_tag,
        battleTime as battle_time_raw,
        strptime(battleTime, '%Y%m%dT%H%M%S.%fZ') as battle_time,
        type as battle_type,
        gameMode.id as game_mode_id,
        gameMode.name as game_mode_name,
        arena.id as arena_id,
        arena.name as arena_name,
        isLadderTournament as is_ladder_tournament,
        deckSelection as deck_selection,
        leagueNumber as league_number,
        coalesce(team, []) as team,
        coalesce(opponent, []) as opponent
    from {{ source('bronze', 'battlelog') }}
    -- Resposta que não é uma lista de batalhas também é gravada no bronze: sem horário, não é batalha.
    where battleTime is not null
),

com_chave as (
    select
        *,
        left(sha256(
            'batalha|' || battle_time_raw || '|' ||
            array_to_string(
                list_sort(list_transform(
                    list_filter(list_concat(team, opponent), lambda p: p.tag is not null and trim(p.tag) <> ''),
                    lambda p: {{ normalizar_tag('p.tag') }}
                )),
                '|'
            )
        ), 16) as battle_id
    from bruto
)

select * exclude (battle_time_raw)
from com_chave
qualify row_number() over (partition by battle_id order by dt, hr, source_player_tag) = 1
