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
-- (scripts/load.sh ja passa a variavel prod_db).
-- Idempotente: recria o servidor e as foreign tables a cada execucao.
-- ============================================================

\if :{?prod_db}
\else
    \set prod_db db_consultpsi
\endif

CREATE EXTENSION IF NOT EXISTS postgres_fdw;

-- CASCADE remove junto o user mapping, as foreign tables do schema
-- "prod" e as views de staging que dependem delas. Os scripts
-- seguintes (04_staging_views) recriam essas views.
DROP SERVER IF EXISTS prod_server CASCADE;

-- host = diretorio do socket Unix: a conexao sai do proprio servidor
-- PostgreSQL para ele mesmo, sem passar pela rede. Funciona no
-- initdb (quando o TCP ainda esta desligado), no container e no CI.
CREATE SERVER prod_server
    FOREIGN DATA WRAPPER postgres_fdw
    OPTIONS (host '/var/run/postgresql', port '5432', dbname :'prod_db');

-- Superusuario conectando pelo socket local (trust na imagem oficial):
-- nao precisa de senha no mapeamento.
CREATE USER MAPPING FOR CURRENT_USER SERVER prod_server;

-- Schema "prod": espelho somente leitura da producao.
-- prontuarios fica de FORA de proposito (dado clinico sensivel, LGPD).
CREATE SCHEMA IF NOT EXISTS prod;

IMPORT FOREIGN SCHEMA public
    LIMIT TO (convenios, terapeutas, pacientes, salas, sessoes)
    FROM SERVER prod_server
    INTO prod;
