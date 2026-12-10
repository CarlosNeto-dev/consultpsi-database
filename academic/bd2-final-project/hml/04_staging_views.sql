-- ============================================================
-- BANCO DE HOMOLOGACAO (DATA WAREHOUSE) - CONSULTORIO
-- 04_staging_views.sql: views de staging sobre a producao
--
-- Disciplina: Banco de Dados 2
-- Autores:    Carlos Neto e Eduarda Sorrentino
-- Banco:      db_consultpsi_hml
--
-- Camada "stg": cada view le as foreign tables do schema "prod"
-- (01_fdw.sql) e ja entrega os dados no formato das dimensoes e
-- da fato. As regras de negocio moram AQUI, num lugar so:
--   - LGPD: nome, cpf, telefone e email do paciente nao passam;
--   - faixa etaria calculada a partir da data de nascimento;
--   - receita so conta para sessao realizada;
--   - valor coberto pelo convenio = valor * percentual / 100.
-- As procedures de 05_load_procedures.sql so copiam daqui.
-- Idempotente: CREATE OR REPLACE VIEW.
-- ============================================================

CREATE SCHEMA IF NOT EXISTS stg;

-- ------------------------------------------------------------
-- Convenios
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW stg.vw_convenio AS
SELECT
    c.id                    AS convenio_id,
    c.nome,
    c.percentual_cobertura
FROM prod.convenios c;

-- ------------------------------------------------------------
-- Terapeutas (dado profissional, publico pelo CRP)
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW stg.vw_terapeuta AS
SELECT
    t.id               AS terapeuta_id,
    t.nome,
    t.especialidade,
    t.data_contratacao
FROM prod.terapeutas t;

-- ------------------------------------------------------------
-- Pacientes SEM dados pessoais (LGPD): so o id e atributos
-- analiticos. A faixa etaria usa a idade na data de hoje.
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW stg.vw_paciente AS
SELECT
    p.id AS paciente_id,
    CASE
        WHEN date_part('year', age(CURRENT_DATE, p.data_nascimento)) < 13 THEN 'crianca'
        WHEN date_part('year', age(CURRENT_DATE, p.data_nascimento)) < 18 THEN 'adolescente'
        WHEN date_part('year', age(CURRENT_DATE, p.data_nascimento)) < 30 THEN 'jovem adulto'
        WHEN date_part('year', age(CURRENT_DATE, p.data_nascimento)) < 60 THEN 'adulto'
        ELSE 'idoso'
    END AS faixa_etaria,
    p.data_cadastro
FROM prod.pacientes p;

-- ------------------------------------------------------------
-- Salas
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW stg.vw_sala AS
SELECT
    s.id     AS sala_id,
    s.numero,
    s.tipo
FROM prod.salas s;

-- ------------------------------------------------------------
-- Sessoes no grao da fato: 1 linha por sessao, com as medidas
-- ja calculadas. LEFT JOIN em convenios porque paciente
-- particular tem convenio_id NULL.
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW stg.vw_sessao AS
SELECT
    s.id                                   AS sessao_id,
    s.data_hora::date                      AS data,
    EXTRACT(HOUR FROM s.data_hora)::int    AS hora,
    s.paciente_id,
    s.terapeuta_id,
    s.sala_id,
    p.convenio_id,
    s.status,
    s.duracao_minutos,
    s.valor,
    CASE WHEN s.status = 'realizada'
         THEN s.valor
         ELSE 0.00
    END                                    AS valor_receita,
    CASE WHEN s.status = 'realizada'
         THEN round(s.valor * COALESCE(c.percentual_cobertura, 0) / 100, 2)
         ELSE 0.00
    END                                    AS valor_coberto_convenio
FROM prod.sessoes s
JOIN prod.pacientes p      ON p.id = s.paciente_id
LEFT JOIN prod.convenios c ON c.id = p.convenio_id;
