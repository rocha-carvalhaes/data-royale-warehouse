# data-royale-warehouse

Warehouse do Data Royale: dbt + DuckDB, rodando no GitHub Actions. Lê o bronze (JSON bruto do `battlelog`, no GCS) e grava as camadas **silver** e **gold** em Parquet num bucket privado. As análises ficam a cargo do Databricks (Free Edition).

Repositório de ingestão (quem gera o bronze, a infraestrutura e as issues): [`data-royale-ingestion`](https://github.com/rocha-carvalhaes/data-royale-ingestion).

## Arquitetura (decisões de 2026-12-23, issue #17 do repositório de ingestão)
- Todos os jogadores desde o início, **inclusive adversários**. É um warehouse de uso do dono: nada daqui vai para a página nem para bucket público.
- Silver e gold em bucket **separado** do bronze. O bronze é write-once e continua assim.
- Incremental por partição `dt=` desde o início (o bronze tem muitos objetos pequenos) e deduplicação por `battle_id`.
- Autenticação do Actions no GCP por Workload Identity Federation, sem chave JSON, só na branch `main` deste repositório.

## Este repositório é público
Nunca versionar dado, amostra do bronze, tag, nome de jogador, chave nem DSN (o `.gitignore` bloqueia os formatos de dado). O log do Actions também é público: o dbt não pode imprimir tag, nome ou contagem por jogador.

## Comandos
```bash
python -m venv .venv && . .venv/bin/activate
pip install -r requirements.txt
dbt parse --profiles-dir .
```
