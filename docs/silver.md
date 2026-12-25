# Silver (modelos, decisões e limites)

Três tabelas Parquet por partição do bronze (`dt`, `hr`), em `gcs://data-royale-warehouse/silver/<tabela>/dt=…/hr=…/`. Reprocessar uma hora sobrescreve só o arquivo dela (idempotente).

| Tabela | Grão | Para quê |
|---|---|---|
| `silver_battles` | uma batalha | modo, arena, horário, coroas por lado, `winner_side` |
| `silver_participants` | jogador × batalha (os dois lados) | troféus, coroas, `result`, elixir vazado, torres, `deck_key` |
| `silver_deck_cards` | carta × baralho × batalha | combinações de cartas e níveis |

`stg_battlelog` (efêmero) lê a partição do bronze com **esquema explícito** (campo ausente vira nulo, campo novo é ignorado até ser pedido) e dá a `battle_id`.

## Decisões e limites
- **`battle_id`:** SHA-256 de `batalha|battleTime|<tags ordenadas>` (16 hex), **sem o segredo do HMAC** da ingestão. Confere com a regra de `battles.py` menos o segredo; não é igual ao id do CSV público. Aguarda aprovação (docs/estado.md): se negada, só a macro/expressão do `stg_battlelog` muda.
- **Sem nome de jogador** na silver. As tags ficam (bucket privado).
- **Deduplicação:** dentro da partição, pelo `battle_id`. **Entre partições não:** a mesma batalha reaparece em horas seguintes. Ler com `qualify row_number() over (partition by battle_id order by bronze_dt, bronze_hr) = 1` e resolver de vez no gold/backfill.
- **`result`** segue a ingestão: coroas do jogador contra as do primeiro adversário.
- **Não existem ainda:** custo de elixir e raridade (não vêm do battlelog), clã e cartas de apoio.
- **Não validado com dados reais:** só o bronze sintético (`tests/fixtures/`) e o CI passaram. Falta rodar o workflow `dbt (manual)` numa hora real e conferir contagens (batalhas únicas por hora, `deck_size` ≠ 8, `winner_side` nulo). Em partição só com resposta que não é lista de batalhas a tabela sai vazia.

## Rodar localmente (sem credencial)
```bash
python tests/fixtures/gerar_bronze_sintetico.py /tmp/bronze
export WAREHOUSE_ROOT=/tmp/warehouse
for m in battles participants deck_cards; do mkdir -p $WAREHOUSE_ROOT/silver/$m/dt=2026-01-01/hr=12; done
dbt build --profiles-dir . --target local --vars "{dt: '2026-01-01', hr: '12', bronze_root: '/tmp/bronze'}"
```
