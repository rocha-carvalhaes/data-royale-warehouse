# CLAUDE.md

Warehouse do Data Royale (dbt + DuckDB no GitHub Actions; silver e gold em Parquet no bucket privado `data-royale-warehouse`, projeto GCP `clash-royale-ingestion`, `us-central1`). Lê o bronze `gs://clash-royale-raw-battlelog/bronze/clash_royale/battlelog/dt=*/hr=*/tag=*/*.json.gz` (privado, write-once).

## Regras que não se negociam
- **Repositório público.** Nunca commitar dado, amostra do bronze, tag, nome de jogador, chave, DSN ou segredo. Amostras para profilar ficam fora do repositório (`.gitignore` bloqueia `amostras/`, `*.json.gz`, `*.parquet` e afins).
- **O log do Actions é público:** o dbt não imprime tag, nome nem contagem por jogador.
- **Nada daqui vai para bucket público ou para a página.** O bronze tem adversários sem pseudonimização. Só um gold agregado pode alimentar algo público, e só por decisão explícita.
- **Autenticação no GCP só por Workload Identity Federation**, sem chave JSON. A identidade vale só para este repositório e a branch `main` (`rocha-carvalhaes/data-royale-warehouse`). Workflows com acesso ao GCP rodam por `schedule` e `workflow_dispatch`, nunca por `pull_request` nem `pull_request_target`. O CI de PR roda sem credenciais.
- O warehouse **só lê** o bronze. Escreve só no bucket do warehouse.
- **`battle_id` tem uma única definição**: a de `battles.py` no repositório de ingestão (a mesma do CSV público). Um teste de contrato compara os dois.

## Identificadores do GCP
- Provedor do Actions: `projects/693997234864/locations/global/workloadIdentityPools/github-actions/providers/data-royale-warehouse`
- Conta de serviço: `data-royale-warehouse-ci@clash-royale-ingestion.iam.gserviceaccount.com` (leitura no bronze, `objectAdmin` só no bucket do warehouse)
- Infra e histórico: `infra/warehouse_gcp.sh` e `docs/mudancas-gcp.md` no repositório de ingestão.

## Camadas
bronze (fonte) → silver (batalhas, participantes, cartas dos decks; Parquet particionado por data, incremental por partição `dt=`, deduplicado por `battle_id`) → gold (resumo por jogador e marts das perguntas da #17).

## Convenções
- **Comece por `docs/estado.md`**: estado, decisões, achados e próximos passos. Sessões sem acesso ao GCP (celular) só rodam o dbt contra o GCP pelo workflow `dbt (manual)`.
- Sem abreviações em nomes de recursos, variáveis e arquivos (`clash-royale-...`, nunca `cr-...`); se encontrar um nome abreviado, aponte e proponha renomear.
- Código, comentários, mensagens de commit e documentação em português; identificadores em inglês; colunas em `snake_case` sem abreviação.
- Mudanças em GCP (permissões, APIs, buckets) são registradas em `docs/mudancas-gcp.md` do repositório de ingestão, com como investigar e desfazer.
- Trabalho novo é registrado nas issues do repositório de ingestão (`rocha-carvalhaes/data-royale-ingestion`, guarda-chuva #17) até este repositório ter as próprias. Commits citam `Refs rocha-carvalhaes/data-royale-ingestion#17`.

## Comandos
```bash
python -m venv .venv && . .venv/bin/activate
pip install -r requirements.txt
dbt parse --profiles-dir .
```

## Pendências
O Databricks Free Edition pode não ler o GCS (armazenamento externo não suportado, segundo a documentação): testar a leitura de um objeto de teste antes de construir a ponte. Se não ler, o gold vai por upload para um Volume.
