# Consultório de Psicologia: Produção e Data Warehouse

Projeto final da disciplina **Banco de Dados 2** (Prof. Wuldson Franco).

**Autores:** Carlos Neto e Eduarda Sorrentino

**Projeto escolhido:** Modelagem dimensional entre bancos de dados (Produção e Homologação).

## O problema

Um consultório de psicologia registra todo dia pacientes, sessões e prontuários. A gestão quer respostas como *quanto faturei por mês*, *qual convênio cobre mais* e *qual faixa etária mais falta*. Fazer essas análises direto no banco do dia a dia tem dois problemas:

- **desempenho:** consultas pesadas disputam recursos com a operação (agendar, atender);
- **privacidade (LGPD):** quem analisa não precisa ver CPF, telefone, e-mail nem anotações clínicas.

## A solução

Dois bancos no mesmo servidor PostgreSQL 16:

| Banco | Papel | Schemas |
|---|---|---|
| `db_consultpsi` | **Produção** (OLTP): o sistema do dia a dia, normalizado | `public` |
| `db_consultpsi_hml` | **Homologação / Data Warehouse** (OLAP): só a modelagem dimensional | `prod`, `stg`, `dw` |

```mermaid
flowchart LR
    P[(db_consultpsi<br/>produção)] -- postgres_fdw --> R[prod<br/>tabelas de fachada<br/>sem prontuários]
    R --> S[stg<br/>views com as<br/>regras de negócio]
    S -- "CALL dw.carregar_dw()" --> D[dw<br/>dimensões + fato]
    D --> A[consultas analíticas]
```

1. **Extração:** o `postgres_fdw` cria, no banco de homologação, tabelas de fachada (schema `prod`) que leem a produção na hora. `prontuarios` não é importada.
2. **Transformação:** views no schema `stg` aplicam as regras de negócio e removem dados pessoais.
3. **Carga:** stored procedures gravam no schema `dw` com UPSERT (`INSERT ... ON CONFLICT`). A carga pode rodar quantas vezes for preciso sem duplicar dados.

## Assuntos da disciplina usados

| Assunto | Onde | Papel no sistema |
|---|---|---|
| Modelagem (conceitual, lógico, físico) | produção e modelo estrela | ver [Modelos](#modelos) |
| **Views** (obrigatório) | `stg.vw_*` (`hml/04_staging_views.sql`); `dw.vw_receita_mensal_terapeuta` (`queries/04_star_analytics.sql`) | camada de staging (regras de negócio e LGPD); relatório de gestão |
| Stored procedures | `dw.carregar_dim_data`, `dw.carregar_dimensoes`, `dw.carregar_fato_sessao`, `dw.carregar_dw` (`hml/05_load_procedures.sql`) | ETL da produção para o DW |
| Triggers | `trg_auditar_prontuarios`, `trg_validar_sessao_prontuario` (`prod/04_audit_trigger.sql`) | auditoria de dado clínico e validação |
| CTE e subquery | `prod/03_seed.sql` (geração do histórico); pergunta 5 de `queries/04_star_analytics.sql` | dados de teste; comparação com a média |

## Modelos

### Produção: modelo conceitual

- Um **convênio** cobre zero ou mais **pacientes**; um paciente tem zero ou um convênio (particular).
- Um **paciente** participa de várias **sessões**; cada sessão é de um paciente.
- Um **terapeuta** conduz várias sessões; cada sessão tem um terapeuta.
- Uma **sala** recebe várias sessões; uma sessão tem zero ou uma sala.
- Uma **sessão** gera zero ou um **prontuário**.

A sessão é a tabela associativa da relação N:N entre paciente e terapeuta.

### Produção: modelo lógico

```mermaid
erDiagram
    CONVENIOS ||--o{ PACIENTES : "cobre"
    PACIENTES ||--o{ SESSOES : "participa"
    TERAPEUTAS ||--o{ SESSOES : "conduz"
    SALAS |o--o{ SESSOES : "recebe"
    SESSOES ||--o| PRONTUARIOS : "gera"
    CONVENIOS {
        int id PK
    }
    PACIENTES {
        int id PK
        int convenio_id FK "nulo = particular"
    }
    TERAPEUTAS {
        int id PK
    }
    SALAS {
        int id PK
    }
    SESSOES {
        int id PK
        int paciente_id FK
        int terapeuta_id FK
        int sala_id FK "nulo = sem sala"
    }
    PRONTUARIOS {
        int id PK
        int sessao_id FK "UNIQUE"
    }
```

### Produção: modelo físico

`prod/01_schema.sql` (tabelas e restrições) e `prod/02_indexes.sql` (índices). Regras garantidas pelo próprio banco:

- `CHECK`: cobertura entre 0 e 100; duração maior que zero; valor não negativo; status e tipo de sala em listas fechadas.
- `EXCLUDE USING gist` (extensão `btree_gist`): um terapeuta, ou uma sala, não pode ter duas sessões ativas no mesmo horário.
- `UNIQUE`: CPF, CRP, e-mail do terapeuta, nome do convênio, número da sala; um prontuário por sessão.
- Índices em todas as chaves estrangeiras, em `data_hora` e um índice parcial para sessões agendadas.

### Data Warehouse: modelo dimensional (estrela)

- **Processo medido:** a sessão de atendimento.
- **Grão:** uma linha por sessão.
- **Dimensões:** data, paciente, terapeuta, sala, convênio, status.

```mermaid
erDiagram
    DIM_DATA ||--o{ FATO_SESSAO : ""
    DIM_PACIENTE ||--o{ FATO_SESSAO : ""
    DIM_TERAPEUTA ||--o{ FATO_SESSAO : ""
    DIM_SALA ||--o{ FATO_SESSAO : ""
    DIM_CONVENIO ||--o{ FATO_SESSAO : ""
    DIM_STATUS ||--o{ FATO_SESSAO : ""
    FATO_SESSAO {
        int sessao_id PK
        int data_sk FK
        int paciente_sk FK
        int terapeuta_sk FK
        int sala_sk FK
        int convenio_sk FK
        int status_sk FK
        numeric valor_receita
        numeric valor_coberto_convenio
        numeric valor_pago_paciente
    }
```

Decisões:

- **Chaves substitutas** (`_sk`), geradas pelo DW; a chave da produção fica como chave natural (`_id`).
- **Membros desconhecidos** com chave 0: convênio "Particular" e sala "Sem sala". A fato nunca tem chave estrangeira nula.
- **SCD tipo 1:** uma mudança na produção sobrescreve o atributo da dimensão, sem histórico.
- **Regra de receita:** só sessão com status `realizada` gera receita; o valor coberto é `valor × percentual_cobertura / 100`. A regra é escrita uma vez, em `stg.vw_sessao`.

## Dicionário de dados

### Produção (`db_consultpsi`, schema `public`)

| Tabela | Coluna | Tipo | Regra / significado |
|---|---|---|---|
| convenios | id | integer identity | PK |
| | nome | varchar(100) | obrigatório, único |
| | percentual_cobertura | numeric(5,2) | 0 a 100 |
| terapeutas | id | integer identity | PK |
| | nome | varchar(150) | obrigatório |
| | crp | varchar(20) | registro profissional, obrigatório, único |
| | especialidade | varchar(100) | opcional |
| | email | varchar(150) | único, opcional |
| | telefone | varchar(20) | opcional |
| | data_contratacao | date | padrão: data atual |
| pacientes | id | integer identity | PK |
| | nome | varchar(150) | dado pessoal |
| | cpf | varchar(14) | dado pessoal, único |
| | data_nascimento | date | obrigatório |
| | telefone, email | varchar | dados pessoais, opcionais |
| | convenio_id | integer | FK `convenios`; nulo = particular |
| | data_cadastro | date | padrão: data atual |
| salas | id | integer identity | PK |
| | numero | varchar(10) | único |
| | tipo | varchar(50) | `presencial` ou `online` |
| sessoes | id | integer identity | PK |
| | paciente_id | integer | FK `pacientes`, obrigatório |
| | terapeuta_id | integer | FK `terapeutas`, obrigatório |
| | sala_id | integer | FK `salas`; nulo = sem sala |
| | data_hora | timestamp | horário da agenda |
| | duracao_minutos | integer | maior que zero, padrão 50 |
| | status | varchar(20) | `agendada`, `realizada`, `cancelada`, `falta` |
| | valor | numeric(8,2) | não negativo |
| prontuarios | id | integer identity | PK |
| | sessao_id | integer | FK `sessoes`, único (1 por sessão) |
| | anotacoes | text | dado clínico sensível |
| | data_registro | timestamp | padrão: agora |
| prontuarios_auditoria | id | integer identity | PK |
| | prontuario_id | integer | sem FK: o registro sobrevive à exclusão |
| | operacao | varchar(10) | `INSERT`, `UPDATE`, `DELETE` |
| | usuario | text | usuário do banco que fez a operação |
| | data_hora | timestamptz | quando |
| | anotacoes_antigas / anotacoes_novas | text | texto antes e depois |

### Data Warehouse (`db_consultpsi_hml`, schema `dw`)

| Tabela | Coluna | Tipo | Regra / significado |
|---|---|---|---|
| dim_data | data_sk | integer | PK no formato AAAAMMDD |
| | data | date | única |
| | ano, trimestre, mes, dia | integer | partes da data |
| | nome_mes, nome_dia_semana | varchar(20) | em português |
| | dia_semana | integer | ISO: 1 = segunda |
| | fim_de_semana | boolean | sábado ou domingo |
| dim_paciente | paciente_sk | integer | PK substituta |
| | paciente_id | integer | chave natural (produção) |
| | faixa_etaria | varchar(20) | criança, adolescente, jovem adulto, adulto, idoso |
| | data_cadastro | date | |
| dim_terapeuta | terapeuta_sk / terapeuta_id | integer | PK substituta / chave natural |
| | nome, especialidade, data_contratacao | | atributos |
| dim_sala | sala_sk / sala_id | integer | 0 = "Sem sala" |
| | numero, tipo | varchar | atributos |
| dim_convenio | convenio_sk / convenio_id | integer | 0 = "Particular" |
| | nome, percentual_cobertura | | atributos |
| dim_status | status_sk | integer | PK substituta |
| | status | varchar(20) | único |
| | gera_receita | boolean | verdadeiro só para `realizada` |
| fato_sessao | sessao_id | integer | PK; grão = uma sessão |
| | data_sk … status_sk | integer | FKs para as 6 dimensões |
| | hora, duracao_minutos | integer | |
| | valor | numeric(8,2) | valor da sessão |
| | valor_receita | numeric(8,2) | `valor` se realizada, senão 0 |
| | valor_coberto_convenio | numeric(8,2) | parte paga pelo convênio |
| | valor_pago_paciente | numeric(8,2) | receita − parte do convênio |
| | carregado_em | timestamptz | quando a carga gravou a linha |

## Como rodar

### Com Docker

```bash
cd docker
cp .env.example .env        # troque POSTGRES_PASSWORD
docker compose up -d
```

Na primeira subida (volume vazio) os dois bancos são criados e carregados automaticamente. Para recarregar do zero, dentro do dev container:

```bash
bash academic/bd2-final-project/scripts/reset-and-load.sh
```

### Sem Docker

Veja a seção "Run without Docker" do [README da raiz](../../README.md): PostgreSQL 16 instalado, Git Bash no Windows e `FDW_HOST=localhost`.

### Ordem dos scripts

`scripts/load.sh` executa, em ordem de nome:

1. `prod/*.sql` no banco `db_consultpsi`: schema, índices, seed (65 sessões), triggers.
2. `hml/*.sql` no banco `db_consultpsi_hml`: ponte (fdw), dimensões, fato, views de staging, procedures, carga inicial.

As consultas de `queries/04_star_analytics.sql` são executadas à mão no banco `db_consultpsi_hml`.

### Conferência rápida

```sql
-- no db_consultpsi_hml
SELECT count(*) FROM prod.sessoes;      -- 65 (lidas da produção)
SELECT count(*) FROM dw.fato_sessao;    -- 65 (uma linha por sessão)
SELECT sum(valor_receita) FROM dw.fato_sessao;  -- 9270.00
```

O CI do GitHub (`.github/workflows/sql.yml`) faz essa mesma carga do zero a cada pull request, duas vezes, nos modos com Docker e sem Docker.
