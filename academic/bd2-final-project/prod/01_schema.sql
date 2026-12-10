-- ============================================================
-- BANCO DE PRODUCAO - CONSULTORIO DE PSICOLOGIA
-- 01_schema.sql: tabelas, chaves e restricoes
--
-- Disciplina: Banco de Dados 2
-- Autores:    Carlos Neto e Eduarda Sorrentino
-- SGBD:       PostgreSQL 16
-- Banco:      db_consultpsi (producao)
--
-- Idempotente: pode rodar varias vezes (IF NOT EXISTS).
-- Ordem: 01_schema -> 02_indexes -> 03_seed
-- ============================================================

-- btree_gist permite misturar "=" (btree) e "&&" (gist) na mesma
-- restricao EXCLUDE. Usado em sessoes para impedir horarios sobrepostos.
CREATE EXTENSION IF NOT EXISTS btree_gist;

-- ------------------------------------------------------------
-- CONVENIOS
-- Planos de saude aceitos pelo consultorio
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS convenios (
    id                    INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nome                  VARCHAR(100) NOT NULL UNIQUE,
    percentual_cobertura  NUMERIC(5,2) NOT NULL
        CHECK (percentual_cobertura BETWEEN 0 AND 100)
);

-- ------------------------------------------------------------
-- TERAPEUTAS
-- Profissionais que atendem no consultorio
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS terapeutas (
    id                 INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nome               VARCHAR(150) NOT NULL,
    crp                VARCHAR(20)  NOT NULL UNIQUE,   -- registro profissional
    especialidade      VARCHAR(100),
    email              VARCHAR(150) UNIQUE,
    telefone           VARCHAR(20),
    data_contratacao   DATE NOT NULL DEFAULT CURRENT_DATE
);

-- ------------------------------------------------------------
-- PACIENTES
-- convenio_id NULL -> paciente particular
-- cpf, telefone e email sao dados pessoais (LGPD): ficam so
-- na producao e nao vao para o banco de homologacao.
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS pacientes (
    id                INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nome              VARCHAR(150) NOT NULL,
    cpf               VARCHAR(14)  NOT NULL UNIQUE,
    data_nascimento   DATE NOT NULL,
    telefone          VARCHAR(20),
    email             VARCHAR(150),
    convenio_id       INTEGER REFERENCES convenios (id),
    data_cadastro     DATE NOT NULL DEFAULT CURRENT_DATE
);

-- ------------------------------------------------------------
-- SALAS
-- Onde as sessoes acontecem (presencial ou online)
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS salas (
    id       INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    numero   VARCHAR(10) NOT NULL UNIQUE,
    tipo     VARCHAR(50) NOT NULL DEFAULT 'presencial'
        CHECK (tipo IN ('presencial', 'online'))
);

-- ------------------------------------------------------------
-- SESSOES
-- Tabela central: cada atendimento agendado ou realizado.
--
-- data_hora e TIMESTAMP (sem fuso) de proposito: e o horario de
-- parede da agenda, e "timestamp + interval" e IMMUTABLE, o que
-- permite usa-lo dentro da restricao EXCLUDE abaixo.
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS sessoes (
    id                INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    paciente_id       INTEGER NOT NULL REFERENCES pacientes (id),
    terapeuta_id      INTEGER NOT NULL REFERENCES terapeutas (id),
    sala_id           INTEGER REFERENCES salas (id),
    data_hora         TIMESTAMP NOT NULL,
    duracao_minutos   INTEGER NOT NULL DEFAULT 50
        CHECK (duracao_minutos > 0),
    status            VARCHAR(20) NOT NULL DEFAULT 'agendada'
        CHECK (status IN ('agendada', 'realizada', 'cancelada', 'falta')),
    valor             NUMERIC(8,2) NOT NULL
        CHECK (valor >= 0),

    -- Um terapeuta nao pode ter duas sessoes ativas no mesmo horario.
    CONSTRAINT sessoes_terapeuta_sem_sobreposicao
        EXCLUDE USING gist (
            terapeuta_id WITH =,
            tsrange(data_hora, data_hora + duracao_minutos * INTERVAL '1 minute') WITH &&
        ) WHERE (status <> 'cancelada'),

    -- Uma sala nao pode ser usada por duas sessoes ativas ao mesmo tempo.
    CONSTRAINT sessoes_sala_sem_sobreposicao
        EXCLUDE USING gist (
            sala_id WITH =,
            tsrange(data_hora, data_hora + duracao_minutos * INTERVAL '1 minute') WITH &&
        ) WHERE (status <> 'cancelada' AND sala_id IS NOT NULL)
);

-- ------------------------------------------------------------
-- PRONTUARIOS
-- Anotacoes clinicas de cada sessao realizada.
-- Separado de proposito: e alvo do trigger de auditoria (LGPD)
-- e nunca e copiado para o banco de homologacao.
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS prontuarios (
    id              INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sessao_id       INTEGER NOT NULL UNIQUE REFERENCES sessoes (id),
    anotacoes       TEXT,
    data_registro   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);
