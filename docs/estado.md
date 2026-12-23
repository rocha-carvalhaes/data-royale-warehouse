# Estado do projeto e como continuar (passagem de contexto)

Este arquivo existe para que uma sessão nova, inclusive no celular (sem as variáveis de ambiente nem a memória do computador do dono), continue de onde paramos. Atualize-o ao fim de cada etapa. **Repositório público: só contagens agregadas, nunca tag, nome ou amostra.**

## O que cada ambiente consegue
- **Sessão na nuvem (celular):** edita código, roda `dbt parse`/`dbt compile`, abre PR, comenta nas issues. **Não tem credencial do GCP**, então não lê o bronze nem grava no bucket.
- **Rodar contra o GCP:** só pelo workflow `dbt (manual)` (`.github/workflows/dbt-manual.yml`), na `main`, via `gh workflow run dbt-manual.yml -f dt=AAAA-MM-DD -f hr=12` e `gh run watch`. Mudou o próprio workflow? Ele só vale depois do merge na `main`.
- **Merge de PR:** feito pelo dono (aplicativo do GitHub).

## Decisões tomadas (2026-12-23)
- dbt + DuckDB no GitHub Actions; silver e gold em Parquet no bucket **privado separado** `data-royale-warehouse`; análise final no Databricks Free Edition; este repositório é **público**.
- O warehouse é do dono: todos os jogadores desde o início, inclusive adversários (que o bronze guarda sem pseudonimização).
- Guarda-chuva: issue #17 em `rocha-carvalhaes/data-royale-ingestion`.

## O que já foi provado
- DuckDB dentro do dbt lê o bronze (JSON gzip no GCS) e grava Parquet no bucket do warehouse (`silver_fumaca`: 1 hora de bronze, ~12,5 mil linhas, ~27 s).
- Autenticação local por `token: google_default`. No Actions o equivalente é a Workload Identity (a provar com o workflow manual).

## Achados que mudam o desenho
- Alguns adversários voltam **500 batalhas distintas** (~3 dias) por consulta, em vez de ~30. Eles são ~29% dos objetos e ~68% dos bytes do bronze. Bronze ≈ 146 MB/dia. **Deduplicar por `battle_id` é obrigatório**, dentro e entre partições.
- Leitura em série de uma partição horária (~70 objetos) leva ~20 s; o dia inteiro, ~8 min. Paralelizar por partição se crescer.
- Quem joga mais é mais enfrentado: a amostra de adversários tende a jogadores muito ativos. Análises devem mostrar o tamanho da amostra.
- `external` do dbt-duckdb reescreve o arquivo inteiro. Para a silver incremental, testar `partition_by` com 2 partições antes de adotar.

## Decisão em aberto: `battle_id`
O do repositório de ingestão usa HMAC com segredo (o CSV público é pseudonimizado). O warehouse público não deve ter o segredo. Proposta: `battle_id` próprio = SHA-256 de `battleTime` + tags brutas ordenadas, calculado só dentro do bucket privado. Consequência: o teste de contrato compara contagens e o conjunto de batalhas, não o texto do id. **Se aprovado, ajustar a regra correspondente em `CLAUDE.md`.**

## Próximos passos, em ordem
1. Dono mergeia as PRs abertas. Dispara `dbt (manual)` com `dt` de ontem: se passar (`PASS=1`), a credencial do Actions está provada.
2. Silver real: `silver_battles` (uma linha por batalha), `silver_participants` (jogador e batalha), `silver_deck_cards` (carta). Incremental por `dt`/`hr`, deduplicada. Rodar com `partition_by` testado.
3. Backfill em lotes por dia (bronze desde ~2026-12-06, em série) e agendamento diário.
4. Consulta: DuckDB local lendo `gcs://data-royale-warehouse/silver/*.parquet`; Databricks depende de teste do dono (leitura de GCS no plano Free; senão, upload do gold para um Volume).
5. Gold: resumo por jogador e marts das perguntas da #17.

## Fora deste repositório (lembrete)
- Corrigir `docs/semear-adversarios.md` do repositório de ingestão (65 MB/dia → ~146 MB/dia) e decidir se reduz a redundância dos adversários de 500 batalhas.
- Acompanhar o uso de CU-h do Neon (cota de 100/mês, zera dia 1º).
