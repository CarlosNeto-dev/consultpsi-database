-- ============================================================
-- BANCO DE PRODUCAO - CONSULTORIO DE PSICOLOGIA
-- 02_indexes.sql: indices de apoio
--
-- Disciplina: Banco de Dados 2
-- Autores:    Carlos Neto e Eduarda Sorrentino
--
-- O PostgreSQL cria indice sozinho para PRIMARY KEY e UNIQUE,
-- mas NAO para FOREIGN KEY. Sem indice na coluna da FK, cada
-- JOIN (e cada DELETE no lado "pai") varre a tabela inteira.
-- ============================================================

-- Chaves estrangeiras
CREATE INDEX IF NOT EXISTS idx_pacientes_convenio_id ON pacientes (convenio_id);
CREATE INDEX IF NOT EXISTS idx_sessoes_paciente_id   ON sessoes (paciente_id);
CREATE INDEX IF NOT EXISTS idx_sessoes_terapeuta_id  ON sessoes (terapeuta_id);
CREATE INDEX IF NOT EXISTS idx_sessoes_sala_id       ON sessoes (sala_id);

-- Consultas por periodo (relatorios, carga do data warehouse)
CREATE INDEX IF NOT EXISTS idx_sessoes_data_hora ON sessoes (data_hora);

-- Indice parcial: so as sessoes agendadas, que e o que a agenda
-- consulta. Menor que um indice na tabela inteira.
CREATE INDEX IF NOT EXISTS idx_sessoes_agendadas
    ON sessoes (terapeuta_id, data_hora)
    WHERE status = 'agendada';
