# Runbook: Ontos no Databricks Free Edition (DAB + Lakebase + Apps)

> [!NOTE]
> Este guia foi escrito para quem está começando do zero, com **uma ação por passo** e um **critério de confirmação ("Deu certo se...")** em cada etapa. Serve também como documentação técnica para alinhamento com o líder de Governança.

## Arquitetura do Projeto

```mermaid
flowchart LR
    DEV["VS Code + Databricks CLI<br/>(repo: ontoslab)"] -->|"OAuth U2M"| DAB["Declarative Automation Bundles<br/>(databricks.yml)"]
    DAB -->|"deploy"| LB["Lakebase Postgres<br/>(projeto: ontos-db)"]
    DAB -->|"deploy"| APP["Databricks App<br/>(ontos-dev)"]
    APP --> LB
    APP --> WH["SQL Warehouse<br/>(2X-Small)"]
    APP --> VOL["Volume UC<br/>(dev.ontos_app.files_app)"]
    WH --> UC["Unity Catalog<br/>(dev.ontos_app.orders)"]
```

---

## Fase 1 — Repositório Git no VS Code (`git clone` vs `git init` vs `bundle init`)

> [!IMPORTANT]
> **Você NÃO precisa rodar `git init`.** Como o repositório `ontoslab` já existe no GitHub (com `README.md`), você usa **`git clone`**. E você **não** precisa rodar `databricks bundle init` se criarmos o `databricks.yml` direto dentro do `ontoslab`.

1. Abra o **VS Code**.
2. Abra o terminal integrado: menu `Terminal` → `New Terminal`.
3. Escolha uma pasta local para seus projetos e clone o repositório:
   ```bash
   git clone https://github.com/jvitorcardoso/ontoslab.git
   ```
4. Abra a pasta clonada no VS Code:
   - Menu `File` → `Open Folder...` → selecione `ontoslab`.
   - **Deu certo se:** no painel lateral esquerdo (Explorer) você vir o arquivo `README.md`.

---

## Fase 2 — Instalar Databricks CLI e Extensão do VS Code

1. No painel lateral de **Extensions** do VS Code (`Ctrl+Shift+X`), busque e instale:
   - **Databricks** (publicada por *Databricks*).
2. No terminal do VS Code, verifique se o **Databricks CLI moderno** está instalado e qual a versão:
   ```bash
   databricks -v
   ```
   - **Requisito oficial para Lakebase em DAB:** versão **`0.287.0` ou superior** (para `postgres_catalogs` e `postgres_synced_tables`, `1.0.0` ou superior).
   - **Se não estiver instalado ou for antigo:** siga a [instalação oficial do Databricks CLI](https://docs.databricks.com/aws/en/dev-tools/cli/install) para o seu sistema operacional (Windows: `winget install Databricks.DatabricksCLI`; macOS: `brew tap databricks/tap && brew install databricks`; Linux: script oficial `curl -fsSL https://raw.githubusercontent.com/databricks/setup-cli/main/install.sh | sh`).
   - **Deu certo se:** `databricks -v` retornar algo `>= 0.287.0`.

---

## Fase 3 — Autenticação OAuth (U2M) no seu Workspace

1. No terminal do VS Code, execute:
   ```bash
   databricks auth login --host https://dbc-23fb7e10-c816.cloud.databricks.com --profile dev
   ```
2. Uma janela do navegador vai abrir. Faça login na sua conta do Databricks Free Edition e autorize o acesso.
3. Volte ao terminal do VS Code e teste a conexão:
   ```bash
   databricks current-user me --profile dev
   ```
   - **Deu certo se:** o terminal mostrar um JSON com seu e-mail/`userName`.
4. Liste o seu SQL Warehouse e **anote o `id`** dele (você vai usar no `databricks.yml`):
   ```bash
   databricks warehouses list --profile dev
   ```
   - **Deu certo se:** aparecer 1 warehouse (tamanho `2X-Small`) e um campo `id`.

> [!TIP]
> **No Free Edition:** antes de seguir, confira uma vez no navegador: clique no seu avatar (canto superior direito) → **Previews** → se existir a opção **On-behalf-of user authorization for Databricks Apps**, deixe em **On**.

---

## Fase 4 — Criar a Estrutura do Bundle (`databricks.yml`)

Dentro da pasta `ontoslab` no VS Code, crie esta estrutura inicial:

```text
ontoslab/
├── databricks.yml            # Configuração principal do DAB + target dev
├── resources/
│   ├── lakebase.yml          # Projeto Lakebase (ontos-db)
│   └── ontos_app.yml         # Recurso Databricks App (ontos-dev)
├── sql/
│   ├── 01_lakebase_init.sql  # Bootstrap único do banco app_ontos
│   └── 02_sample_orders.sql  # Seu DDL de dev.ontos_app.orders versionado
└── ontos/                    # (Etapa 6) código-fonte clonado de databrickslabs/ontos
```

### 4.1 — `databricks.yml`
```yaml
bundle:
  name: ontoslab

include:
  - resources/*.yml

variables:
  sql_warehouse_id:
    description: "ID do SQL Warehouse 2X-Small do workspace"
    default: "<COLE_AQUI_O_ID_DO_WAREHOUSE>"
  catalog_name:
    default: "dev"
  schema_name:
    default: "ontos_app"
  volume_name:
    default: "files_app"

targets:
  dev:
    mode: development
    default: true
    workspace:
      host: https://dbc-23fb7e10-c816.cloud.databricks.com
      profile: dev
```

### 4.2 — `resources/lakebase.yml`
```yaml
resources:
  postgres_projects:
    ontos_db:
      project_id: "ontos-db"
      display_name: "Ontos Metadata DB"
      pg_version: 17
```

> [!WARNING]
> **Limite do Free Edition:** você pode ter apenas **1 projeto Lakebase** por conta (com compute *scale-to-zero*). Todo projeto novo já nasce automaticamente com uma branch `production` e um endpoint primário de leitura/escrita — por isso não criamos uma segunda branch neste lab.

---

## Fase 5 — Validar e Subir o Lakebase via DAB

1. Ainda no terminal do VS Code (dentro de `ontoslab`), valide o bundle:
   ```bash
   databricks bundle validate -t dev
   ```
   - **Deu certo se:** aparecer `Validation OK!` (sem erros de YAML ou de autenticação).
2. Faça o deploy para criar o projeto Lakebase `ontos-db`:
   ```bash
   databricks bundle deploy -t dev
   ```
   - **Deu certo se:** o comando terminar sem erro.
3. Confirme no navegador:
   - Vá em **Lakebase → Projects** e confirme que **`Ontos Metadata DB` (`ontos-db`)** aparece com a branch `production`.
4. Abra o editor SQL da branch `production` (menu `⋮` → **Query**) e rode **uma única vez**:
   ```sql
   CREATE DATABASE app_ontos;
   GRANT ALL ON DATABASE app_ontos TO PUBLIC;
   ```
   - **Deu certo se:** o retorno for `OK`.
   - **Por que `TO PUBLIC`?** Porque o *Service Principal* do Ontos ainda não existe — ele só nasce quando o app é implantado. Sem essa permissão prévia, o Ontos falha ao criar as tabelas internas no primeiro startup.

---

## Fase 6 — Baixar o Código do Ontos e Declarar o App no DAB

1. No terminal (ainda dentro de `ontoslab`), baixe o repositório oficial do Ontos:
   ```bash
   git clone https://github.com/databrickslabs/ontos.git ontos_src
   ```
   *(Adicione `ontos_src/` ao `.gitignore` do seu repo `ontoslab` para não commitar um repo dentro do outro.)*

2. Crie o arquivo **`resources/ontos_app.yml`** (alinhado com o `src/manifest.yaml` real do Ontos — **não** use o `src/databricks.yaml` incompleto do repo oficial):
   ```yaml
   resources:
     apps:
       ontos:
         name: "ontos-dev"
         description: "Ontos - Business Catalog for Unity Catalog"
         source_code_path: ../ontos_src/src
         resources:
           - name: "postgres"
             description: "Lakebase database for Ontos metadata"
             postgres:
               branch: "projects/ontos-db/branches/production"
               database: "projects/ontos-db/branches/production/databases/app_ontos"
               permission: "CAN_CONNECT_AND_CREATE"
           - name: "sql-warehouse"
             description: "SQL warehouse for querying datasets"
             sql_warehouse:
               id: ${var.sql_warehouse_id}
               permission: "CAN_USE"
           - name: "volume"
             description: "Volume for attachments and audit logs"
             uc_securable:
               securable_type: "VOLUME"
               securable_full_name: "${var.catalog_name}.${var.schema_name}.${var.volume_name}"
               permission: "WRITE_VOLUME"
         user_api_scopes:
           - "sql"
           - "files"
           - "genie"
           - "catalog.connections"
           - "catalog.catalogs:read"
           - "catalog.schemas:read"
           - "catalog.tables:read"
   ```

> [!TIP]
> **Sobre `model-service` (IA / "Ask Ontos"):** deixamos fora no primeiro deploy para garantir que o app suba limpo no Free Edition. Depois que o Ontos estiver rodando, você pode testar adicionar `model-service` + escopos `ai-gateway` e `serving.serving-endpoints` se o modelo estiver disponível no seu workspace.

3. Valide o bundle completo:
   ```bash
   databricks bundle validate -t dev
   ```
   - **Deu certo se:** aparecer `Validation OK!`. *(Se reclamar de algum campo em `resources.apps.ontos.resources`, cole a mensagem de erro exata aqui que ajustamos juntos.)*
4. Faça o deploy e inicie o app:
   ```bash
   databricks bundle deploy -t dev
   databricks bundle run ontos -t dev
   ```
   - **Deu certo se:** em **Compute → Apps → `ontos-dev`**, o status ficar **Running** e aparecer a URL do app.
   - **Lembrete Free Edition:** o app para automaticamente após **24 horas**; para religar, basta clicar em *Start* ou rodar `databricks bundle run ontos -t dev`.

5. **Primeiro acesso:** clique na URL do app e clique em **Authorize** para conceder as permissões *on-behalf-of*.

---

## Fase 7 — Carregar Dados de Demonstração (para testar tudo rápido)

O Ontos traz 5 pacotes prontos: `retail`, `hls`, `fsi`, `mfg`, `auto`.

1. Com o app aberto, altere a URL no navegador adicionando `/docs` no final:
   `https://<url-do-seu-app>/docs`
2. Procure por **`demo`** e execute `POST /api/settings/demo-data/load` com `preset = retail`.
   - **Se der erro 403 / falta de permissão Admin:** adicione a variável de ambiente `DEMO_SETUP_TOKEN` (com uma string aleatória de 32+ caracteres) no `ontos_src/src/app.yaml`, rode `databricks bundle deploy -t dev`, clique em **Authorize** no topo do `/docs`, cole o valor em `X-Demo-Setup-Token` e execute novamente. Depois remova a variável.
3. Volte para a URL principal do app (sem `/docs`) e recarregue a página.
   - **Deu certo se:** você já vir domínios, produtos de dados, contratos e conceitos semânticos preenchidos.

---

## Fase 8 — Checklist de Teste de TODAS as Funcionalidades (com Governança)

Use esta tabela para validar cada promessa do Ontos e anotar o valor de negócio para o líder de Governança:

| # | Funcionalidade | O que testar na prática | Valor para Governança / Negócio |
|---|---|---|---|
| 1 | **Estrutura Organizacional & RBAC** | Explorar *Domains*, *Teams*, *Projects* e papéis (`Admin`, `Data Governance Officer`, `Data Steward`, `Data Producer`, `Data Consumer`, `Security Officer`) | Define donos claros e segregação de função no modelo *Data Mesh* |
| 2 | **Datasets & Ativos Reais** | Registrar a tabela física **`dev.ontos_app.orders`** criada no seu catálogo | Mostra a ponte entre Unity Catalog (técnico) e catálogo de negócio |
| 3 | **Data Products (ODPS)** | Criar um produto (ex.: *Pedidos de Venda*) agrupando `orders` com owner e ciclo de vida | Transforma tabelas soltas em produtos descobríveis e gerenciáveis |
| 4 | **Data Contracts (ODCS v3.1.0)** | Definir schema, regras de qualidade por coluna e SLOs para `orders` | Formaliza o acordo produtor ↔ consumidor antes de quebrar dashboards |
| 5 | **Modelo Semântico & Glossário** | Criar termos (*Valor Total*, *Status do Pedido*) e vincular às colunas `o_totalprice`, `o_orderstatus` | Padroniza vocabulário corporativo e elimina métricas duplicadas |
| 6 | **Compliance Automation (DSL)** | Criar/rodar uma regra declarativa (ex.: exigir *owner* e descrição) e ver o *compliance score* | Audita governança continuamente sem planilhas manuais |
| 7 | **Maturity Assessment** | Conferir a pontuação de maturidade de um produto/contrato | Ajuda a priorizar onde investir esforço de governança |
| 8 | **Asset Review Workflows** | Submeter um produto/contrato para aprovação como *Data Steward* | Cria trilha de auditoria antes de promover ativos para produção |
| 9 | **IA ("Ask Ontos") & MCP** | *(Opcional no Free Edition)* testar endpoint LLM e consultar o catálogo via linguagem natural | Acelera autoatendimento e descoberta para áreas de negócio |
