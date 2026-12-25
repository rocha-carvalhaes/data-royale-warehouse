-- Falha se o mesmo jogador aparecer duas vezes na mesma batalha.
select battle_id, player_tag, count(*) as ocorrencias
from {{ ref('silver_participants') }}
group by 1, 2
having count(*) > 1
