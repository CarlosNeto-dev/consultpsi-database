-- ============================================================
-- BANCO DE HOMOLOGACAO (DATA WAREHOUSE) - CONSULTORIO
-- 01_fdw.sql: liga o banco de homologacao ao banco de producao
--
-- Disciplina: Banco de Dados 2
-- Autores:    Carlos Neto e Eduarda Sorrentino
-- Banco:      db_consultpsi_hml (homologacao)
--
-- postgres_fdw (Foreign Data Wrapper) faz tabelas de OUTRO banco
-- aparecerem aqui como "foreign tables". O SELECT e feito aqui,
-- mas os dados sao lidos da producao no momento da consulta.
--
-- Rodar com: psql -d db_consultpsi_hml -v prod_db=db_consultpsi -f 01_fdw.sql
-- (scripts/load.sh ja passa as variaveis).
-- Idempotente: recria o servidor e as foreign tables a cada execucao.
--
-- Variaveis do psql (todas opcionais):
--   prod_db       banco de producao            (padrao: db_consultpsi)
--   fdw_host      onde a producao escuta, visto pelo SERVIDOR
--                 (padrao: /var/run/postgresql = socket Unix do container)
--   fdw_port      porta                        (padrao: 5432)
--   fdw_user      usuario na producao          (padrao: o usuario atual)
--   fdw_password  senha; so precisa quando a conexao e por TCP
--                 (PostgreSQL instalado na maquina, sem Docker)
-- A senha NUNCA fica escrita neste arquivo: ela chega por variavel,
-- que o load.sh le do ambiente (FDW_PASSWORD ou PGPASSWORD).
-- ============================================================

\if :{?prod_db}
\else
    \set prod_db db_consultpsi
\endif
\if :{?fdw_host}
\else
    \set fdw_host /var/run/postgresql
\endif
\if :{?fdw_port}
\else
    \set fdw_port 5432
\endif
\if :{?fdw_user}
\else
    \set fdw_user :USER
\endif

CREATE EXTENSION IF NOT EXISTS postgres_fdw;

-- CASCADE remove junto o user mapping, as foreign tables do schema
-- "prod" e as views de staging que dependem delas. Os scripts
-- seguintes (04_staging_views) recriam essas views.
DROP SERVER IF EXISTS prod_server CASCADE;

-- Com Docker, host = diretorio do socket Unix: a conexao sai do proprio
-- servidor PostgreSQL para ele mesmo, sem passar pela rede. Funciona no
-- initdb (quando o TCP ainda esta desligado), no container e no CI.
-- Sem Docker, host = localhost (TCP).
CREATE SERVER prod_server
    FOREIGN DATA WRAPPER postgres_fdw
    OPTIONS (host :'fdw_host', port :'fdw_port', dbname :'prod_db');

\if :{?fdw_password}
    -- TCP com senha (PostgreSQL local): o postgres_fdw precisa de
    -- usuario e senha no mapeamento para autenticar na producao.
    CREATE USER MAPPING FOR CURRENT_USER SERVER prod_server
        OPTIONS (user :'fdw_user', password :'fdw_password');
\else
    -- Socket local do container (trust na imagem oficial) e superusuario:
    -- nao precisa de senha no mapeamento.
    CREATE USER MAPPING FOR CURRENT_USER SERVER prod_server;
\endif

-- Schema "prod": espelho somente leitura da producao.
-- prontuarios fica de FORA de proposito (dado clinico sensivel, LGPD).
CREATE SCHEMA IF NOT EXISTS prod;

IMPORT FOREIGN SCHEMA public
    LIMIT TO (convenios, terapeutas, pacientes, salas, sessoes)
    FROM SERVER prod_server
    INTO prod;
