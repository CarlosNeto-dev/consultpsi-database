# Roteiro da apresentação

Apresentação técnica (formato de entrevista) de cerca de 10 minutos. Apresentador: Carlos Neto. Autores do projeto: Carlos Neto e Eduarda Sorrentino.

## Antes de começar (5 minutos antes)

1. Docker Desktop aberto, com **Engine running**.
2. Na pasta `docker`: `docker compose up -d` e depois `docker compose ps` (os dois containers `Up`, o banco `healthy`).
3. **Dados no estado original.** As demonstrações dos passos 3 e 6 alteram os dados (o prontuário 1 vira "teste", a sessão 9 vira realizada, a receita vira 9470.00). Depois de cada ensaio, e antes da apresentação, recarregue:

   ```powershell
   docker exec postgres-workspace bash /workspace/academic/bd2-final-project/scripts/reset-and-load.sh
   ```

   Confira: `SELECT sum(valor_receita) FROM dw.fato_sessao;` no `db_consultpsi_hml` deve dar `9270.00`.
4. No Cursor, conexão SQLTools aberta nos dois bancos: `db_consultpsi` e `db_consultpsi_hml`, porta `5432`. O host depende de onde o Cursor está:
   - Cursor aberto normalmente, na pasta do projeto no seu computador: host `localhost`;
   - Cursor aberto dentro do container (**Reopen in Container**): host `postgres`.
5. Abertos em abas: `prod/01_schema.sql`, `hml/01_fdw.sql`, `hml/04_staging_views.sql`, `hml/05_load_procedures.sql`, `queries/04_star_analytics.sql`.
6. Plano B, se o SQLTools falhar: rodar os mesmos SQL pelo terminal, direto no container do banco.

   ```powershell
   docker exec postgres-db psql -U postgres -d db_consultpsi -c "SELECT count(*) FROM sessoes;"
   docker exec postgres-db psql -U postgres -d db_consultpsi_hml -f /project/queries/04_star_analytics.sql
   ```

   Se o Docker falhar: o README do projeto no GitHub (diagramas) e a aba Actions com o CI verde.

## Roteiro

### 1. O problema e a solução (1 min)

> "O consultório tem um banco do dia a dia: pacientes, sessões, prontuários. A gestão quer saber faturamento, faltas, convênios. Fazer isso na produção pesa na operação e expõe dados pessoais. Então criamos dois bancos: a produção e um data warehouse só com a modelagem dimensional, ligados pelo postgres_fdw."

Mostrar o diagrama de fluxo do README: produção → `prod` → `stg` → `dw`.

### 2. A produção (2 min)

Arquivo `prod/01_schema.sql`.

- As 6 tabelas e as chaves estrangeiras. A ordem de criação segue as dependências.
- As regras no próprio banco: `CHECK`, `UNIQUE` e o `EXCLUDE` contra horário sobreposto.
- Demonstração ao vivo, no `db_consultpsi`:

```sql
INSERT INTO sessoes (paciente_id, terapeuta_id, sala_id, data_hora, valor)
VALUES (2, 1, 2, '2024-04-02 09:20', 100);
```

Resultado esperado: erro `sessoes_terapeuta_sem_sobreposicao`. A terapeuta 1 já tem sessão das 9h00 às 9h50.

### 3. O trigger do prontuário (1 min)

Arquivo `prod/04_audit_trigger.sql`.

```sql
UPDATE prontuarios SET anotacoes = 'teste' WHERE sessao_id = 1;
SELECT operacao, prontuario_id, usuario, anotacoes_antigas, anotacoes_novas
FROM prontuarios_auditoria ORDER BY id DESC LIMIT 1;

INSERT INTO prontuarios (sessao_id, anotacoes) VALUES (9, 'teste');
```

Resultado esperado: a auditoria registra o UPDATE; o INSERT é bloqueado (sessão 9 está agendada).

### 4. A ponte entre os bancos (1 min)

Arquivo `hml/01_fdw.sql`. No `db_consultpsi_hml`:

```sql
SELECT count(*) FROM prod.sessoes;   -- 65, lidas da produção na hora
SELECT * FROM prod.prontuarios;      -- erro: a tabela não existe aqui (LGPD)
```

### 5. Staging e modelo estrela (2 min)

- `hml/04_staging_views.sql`: as regras de negócio num lugar só (receita só para sessão realizada, valor coberto, faixa etária, sem dados pessoais). É aqui que entra o assunto obrigatório, Views.
- O diagrama da estrela no README: a fato no centro, grão de uma linha por sessão, 6 dimensões, chaves substitutas, membro desconhecido com chave 0.

### 6. A carga, com as stored procedures (2 min)

Arquivo `hml/05_load_procedures.sql`. Demonstrar que a carga reflete a produção:

```sql
-- no db_consultpsi
UPDATE sessoes SET status = 'realizada' WHERE id = 9;

-- no db_consultpsi_hml
CALL dw.carregar_dw();
SELECT sum(valor_receita) FROM dw.fato_sessao;   -- era 9270.00, passa a 9470.00
```

Pontos a citar: UPSERT (`ON CONFLICT`), a carga pode rodar de novo sem duplicar, e a ordem (datas e dimensões antes da fato).

### 7. As análises (1 min)

Arquivo `queries/04_star_analytics.sql`: rodar a pergunta 2 (receita por convênio, com "Particular") e a view `dw.vw_receita_mensal_terapeuta`.

### Fechamento (30 s)

> "Tudo é reproduzível: o Docker carrega os dois bancos na primeira subida, roda também sem Docker, e o CI do GitHub carrega tudo do zero a cada pull request."

## Perguntas prováveis

| Pergunta | Resposta curta |
|---|---|
| Por que dois bancos e não um? | Isolamento da carga analítica e do acesso a dados pessoais. Com um banco só seria mais simples, mas análise e operação disputariam recursos e o analista entraria no mesmo banco que tem CPF e prontuários. O enunciado também pede dois bancos. |
| O que é o postgres_fdw? | Foreign Data Wrapper: tabelas de fachada que leem outro banco na hora da consulta. Um banco PostgreSQL não consulta outro diretamente. |
| Por que `prontuarios` não está no DW? | É dado clínico sensível (LGPD) e não é necessário para as análises. |
| Onde estão as Views e por quê? | No schema `stg`: aplicam as regras de negócio e escondem dados pessoais antes da carga, num lugar só. E `dw.vw_receita_mensal_terapeuta`, como relatório. |
| O que é fato, dimensão e grão? | Fato: o acontecimento medido, com números (a sessão). Dimensão: o contexto para agrupar (quando, quem, onde). Grão: o que uma linha da fato representa, aqui uma sessão. |
| Por que `paciente_sk` e não `paciente_id` na fato? | Chave substituta do DW: permite o membro desconhecido (0), independe da numeração da produção e permitiria histórico (SCD 2). |
| O que acontece se a carga rodar duas vezes? | Nada duplica: UPSERT pela chave natural nas dimensões e por `sessao_id` na fato. |
| Por que o `EXCLUDE` e não uma checagem no back-end? | Duas pessoas agendando no mesmo segundo passam pela checagem do back-end; o banco enxerga as duas operações e recusa a segunda. Também vale para quem acessa o banco direto. |
| Por que trigger de validação é BEFORE e o de auditoria é AFTER? | BEFORE roda antes de gravar e pode impedir. AFTER registra o que já aconteceu. |
| Como o DW se mantém atualizado? | `CALL dw.carregar_dw()`; numa empresa, agendado (por exemplo, toda madrugada). |
| View comum ou materializada? | Comum: sempre atualizada, recalcula a cada consulta. Materializada: guarda o resultado, rápida, mas precisa de `REFRESH MATERIALIZED VIEW`. |
| Usaram a base da aula? | A produção parte da base da disciplina, como o sistema de origem de um DW real. O trabalho do projeto é o banco dimensional, a ponte, a carga e as regras adicionadas à produção. |
