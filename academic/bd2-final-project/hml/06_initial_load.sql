-- ============================================================
-- BANCO DE HOMOLOGACAO (DATA WAREHOUSE) - CONSULTORIO
-- 06_initial_load.sql: primeira carga do data warehouse
--
-- Disciplina: Banco de Dados 2
-- Autores:    Carlos Neto e Eduarda Sorrentino
-- Banco:      db_consultpsi_hml
--
-- Chama a procedure que orquestra a carga. Pode rodar de novo a
-- qualquer momento (UPSERT): atualiza o DW com a producao atual.
-- ============================================================

CALL dw.carregar_dw();
