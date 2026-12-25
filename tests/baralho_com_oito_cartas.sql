{{ config(severity='warn') }}
-- Aviso (não falha): baralho de tamanho diferente de 8 pode ser modo de jogo especial ou campo faltando no bronze.
select battle_id, player_tag, deck_size
from {{ ref('silver_participants') }}
where deck_size <> 8
