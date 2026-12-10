
-- ============================================================
-- BANCO DE HOMOLOGACAO (DATA WAREHOUSE) - CONSULTORIO
-- 03_fact_table.sql: criacao da tabela fato
--
-- Disciplina: Banco de Dados 2
-- Autores:    Carlos Neto e Eduarda Sorrentino
-- Banco:      db_consultpsi_hml (homologacao)
-- Issue #7:   Star schema dimension and fact tables
--
-- Granularidade: uma linha por sessao.
-- Script idempotente.
-- ============================================================

CREATE TABLE IF NOT EXISTS dw.fato_sessao (
    sessao_id INTEGER PRIMARY KEY,

    -- Chaves das dimensoes
    data_sk INTEGER NOT NULL
        REFERENCES dw.dim_data(data_sk),

    paciente_sk INTEGER NOT NULL
        REFERENCES dw.dim_paciente(paciente_sk),

    terapeuta_sk INTEGER NOT NULL
        REFERENCES dw.dim_terapeuta(terapeuta_sk),

    sala_sk INTEGER NOT NULL
        REFERENCES dw.dim_sala(sala_sk),

    convenio_sk INTEGER NOT NULL
        REFERENCES dw.dim_convenio(convenio_sk),

    status_sk INTEGER NOT NULL
        REFERENCES dw.dim_status(status_sk),

    -- Informacoes da sessao
    hora INTEGER NOT NULL,
    duracao_minutos INTEGER NOT NULL,

    -- Medidas financeiras
    valor NUMERIC(8,2) NOT NULL,
    valor_receita NUMERIC(8,2) NOT NULL,
    valor_coberto_convenio NUMERIC(8,2) NOT NULL,
    valor_pago_paciente NUMERIC(8,2) NOT NULL,

    -- Controle de carregamento
    carregado_em TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
