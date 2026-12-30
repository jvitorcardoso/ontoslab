# OntosLab — Laboratório de Governança com Ontos no Databricks

Projeto em **Declarative Automation Bundles (DAB)** para provisionar e testar o [Ontos](https://github.com/databrickslabs/ontos) (*Business Catalog for Unity Catalog*) com **Lakebase Postgres** e **Databricks Apps** no Databricks Free Edition.

## Estrutura do Repositório

```text
ontoslab/
├── databricks.yml                 # Configuração principal do DAB + target dev
├── resources/
│   ├── lakebase.yml               # Projeto Lakebase (ontos-db)
│   └── ontos_app.yml.template     # App Ontos (renomear para .yml na Fase 6)
├── sql/
│   ├── 01_lakebase_init.sql       # Bootstrap único do banco app_ontos
│   └── 02_sample_orders.sql       # DDL da tabela de teste dev.ontos_app.orders
└── docs/
    └── runbook_ontos_dab.md       # Passo a passo completo + checklist de testes
```

## Guia Passo a Passo

Consulte [docs/runbook_ontos_dab.md](docs/runbook_ontos_dab.md) para as instruções curtas e detalhadas desde o `git clone` no VS Code, autenticação OAuth U2M, criação do Lakebase, deploy do Databricks App e roteiro completo de testes com Governança.

## Resumo Rápido dos Comandos

```bash
# 1. Autenticar no workspace
databricks auth login --host https://dbc-23fb7e10-c816.cloud.databricks.com --profile dev

# 2. Obter o ID do SQL Warehouse e preencher em databricks.yml
databricks warehouses list --profile dev

# 3. Validar e subir o Lakebase (Fase 5)
databricks bundle validate -t dev
databricks bundle deploy -t dev

# 4. Após rodar sql/01_lakebase_init.sql no Lakebase, clonar o Ontos e ativar o app (Fase 6)
git clone https://github.com/databrickslabs/ontos.git ontos_src
mv resources/ontos_app.yml.template resources/ontos_app.yml
databricks bundle validate -t dev
databricks bundle deploy -t dev
databricks bundle run ontos -t dev
```
