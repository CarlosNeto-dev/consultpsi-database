-- ============================================================
-- CONSULTÓRIO DE PSICOLOGIA - SCRIPT DE CRIAÇÃO DO BANCO
-- Disciplina: Banco de Dados Avançado
-- Aula 2: Distribuição da base de dados e primeira modelagem
-- SGBD: PostgreSQL
-- ============================================================

-- Caso precise recomeçar do zero durante a aula:
-- DROP TABLE IF EXISTS prontuarios, sessoes, salas, pacientes, terapeutas, convenios CASCADE;

-- ------------------------------------------------------------
-- CONVENIOS
-- Planos de saúde aceitos pelo consultório
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS convenios (
    id                    SERIAL PRIMARY KEY,
    nome                  VARCHAR(100) NOT NULL,
    percentual_cobertura  NUMERIC(5,2) NOT NULL
        CHECK (percentual_cobertura BETWEEN 0 AND 100)
);

-- ------------------------------------------------------------
-- TERAPEUTAS
-- Profissionais que atendem no consultório
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS terapeutas (
    id                 SERIAL PRIMARY KEY,
    nome               VARCHAR(150) NOT NULL,
    crp                VARCHAR(20) NOT NULL UNIQUE,   -- registro profissional
    especialidade      VARCHAR(100),
    email              VARCHAR(150) UNIQUE,
    telefone           VARCHAR(20),
    data_contratacao   DATE NOT NULL DEFAULT CURRENT_DATE
);

-- ------------------------------------------------------------
-- PACIENTES
-- convenio_id pode ser NULL -> paciente particular
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS pacientes (
    id                SERIAL PRIMARY KEY,
    nome              VARCHAR(150) NOT NULL,
    cpf               VARCHAR(14) NOT NULL UNIQUE,
    data_nascimento   DATE NOT NULL,
    telefone          VARCHAR(20),
    email             VARCHAR(150),
    convenio_id       INTEGER REFERENCES convenios(id),
    data_cadastro     DATE NOT NULL DEFAULT CURRENT_DATE
);

-- ------------------------------------------------------------
-- SALAS
-- Onde as sessões acontecem (presencial ou online)
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS salas (
    id       SERIAL PRIMARY KEY,
    numero   VARCHAR(10) NOT NULL UNIQUE,
    tipo     VARCHAR(50) NOT NULL DEFAULT 'presencial'
        CHECK (tipo IN ('presencial', 'online'))
);

-- ------------------------------------------------------------
-- SESSOES
-- Tabela central: cada atendimento agendado/realizado
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS sessoes (
    id                SERIAL PRIMARY KEY,
    paciente_id       INTEGER NOT NULL REFERENCES pacientes(id),
    terapeuta_id      INTEGER NOT NULL REFERENCES terapeutas(id),
    sala_id           INTEGER REFERENCES salas(id),
    data_hora         TIMESTAMP NOT NULL,
    duracao_minutos   INTEGER NOT NULL DEFAULT 50,
    status            VARCHAR(20) NOT NULL DEFAULT 'agendada'
        CHECK (status IN ('agendada', 'realizada', 'cancelada', 'falta')),
    valor             NUMERIC(8,2) NOT NULL
);

-- ------------------------------------------------------------
-- PRONTUARIOS
-- Anotações clínicas de cada sessão realizada.
-- Separado de propósito: mais pra frente vira alvo de
-- trigger de auditoria e controle de acesso (LGPD).
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS prontuarios (
    id              SERIAL PRIMARY KEY,
    sessao_id       INTEGER NOT NULL UNIQUE REFERENCES sessoes(id),
    anotacoes       TEXT,
    data_registro   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- ============================================================
-- CONSULTÓRIO DE PSICOLOGIA - SCRIPT DE INSERTS (DADOS DE TESTE)
-- Rodar depois de 01_create_consultorio.sql
-- ============================================================

-- ------------------------------------------------------------
-- CONVENIOS
-- ------------------------------------------------------------
INSERT INTO convenios (nome, percentual_cobertura) VALUES
('Unimed', 80.00),
('Bradesco Saúde', 70.00),
('Amil', 60.00),
('SulAmérica', 75.00);
-- id 5 fica livre de propósito: pacientes particulares terão convenio_id NULL

-- ------------------------------------------------------------
-- TERAPEUTAS
-- ------------------------------------------------------------
INSERT INTO terapeutas (nome, crp, especialidade, email, telefone, data_contratacao) VALUES
('Ana Beatriz Souza',  '06/12345', 'Terapia Cognitivo-Comportamental', 'ana.souza@consultorio.com',   '(83) 99111-1111', '2022-02-01'),
('Carlos Eduardo Lima','06/23456', 'Psicanálise',                      'carlos.lima@consultorio.com', '(83) 99222-2222', '2021-06-15'),
('Fernanda Ribeiro',   '06/34567', 'Terapia Infantil',                 'fernanda.ribeiro@consultorio.com', '(83) 99333-3333', '2023-01-10'),
('João Pedro Alves',   '06/45678', 'Terapia de Casal',                 'joao.alves@consultorio.com',  '(83) 99444-4444', '2020-09-20');

-- ------------------------------------------------------------
-- PACIENTES (alguns com convênio, alguns particulares)
-- ------------------------------------------------------------
INSERT INTO pacientes (nome, cpf, data_nascimento, telefone, email, convenio_id, data_cadastro) VALUES
('Mariana Costa',     '111.111.111-11', '1995-03-14', '(83) 98111-0001', 'mariana.costa@email.com',  1, '2024-01-10'),
('Pedro Henrique',    '222.222.222-22', '1988-07-22', '(83) 98111-0002', 'pedro.henrique@email.com', 2, '2024-01-15'),
('Juliana Martins',   '333.333.333-33', '2001-11-05', '(83) 98111-0003', 'juliana.martins@email.com', NULL, '2024-02-01'),
('Rafael Souza',      '444.444.444-44', '1979-05-30', '(83) 98111-0004', 'rafael.souza@email.com',   3, '2024-02-10'),
('Camila Fernandes',  '555.555.555-55', '1993-09-18', '(83) 98111-0005', 'camila.fernandes@email.com', NULL, '2024-02-20'),
('Lucas Oliveira',    '666.666.666-66', '2010-12-01', '(83) 98111-0006', 'lucas.oliveira@email.com', 1, '2024-03-01'),
('Beatriz Almeida',   '777.777.777-77', '1985-04-25', '(83) 98111-0007', 'beatriz.almeida@email.com', 4, '2024-03-05'),
('Gustavo Pereira',   '888.888.888-88', '1998-02-14', '(83) 98111-0008', 'gustavo.pereira@email.com', 2, '2024-03-12');

-- ------------------------------------------------------------
-- SALAS
-- ------------------------------------------------------------
INSERT INTO salas (numero, tipo) VALUES
('101', 'presencial'),
('102', 'presencial'),
('ONLINE-1', 'online');

-- ------------------------------------------------------------
-- SESSOES
-- Mistura de status (realizada, agendada, cancelada, falta)
-- pra dar material real pra WHERE, agregação, etc.
-- ------------------------------------------------------------
INSERT INTO sessoes (paciente_id, terapeuta_id, sala_id, data_hora, duracao_minutos, status, valor) VALUES
(1, 1, 1, '2024-04-02 09:00', 50, 'realizada', 200.00),
(1, 1, 1, '2024-04-09 09:00', 50, 'realizada', 200.00),
(2, 2, 2, '2024-04-03 10:00', 50, 'realizada', 220.00),
(3, 1, 3, '2024-04-03 14:00', 50, 'realizada', 180.00),
(4, 3, 1, '2024-04-04 08:00', 50, 'falta',      0.00),
(5, 4, 2, '2024-04-04 16:00', 60, 'realizada', 250.00),
(6, 3, 1, '2024-04-05 11:00', 50, 'realizada', 180.00),
(7, 2, 3, '2024-04-05 15:00', 50, 'cancelada',   0.00),
(8, 1, 1, '2024-04-08 09:00', 50, 'agendada',  200.00),
(2, 2, 2, '2024-04-10 10:00', 50, 'agendada',  220.00),
(1, 1, 1, '2024-04-16 09:00', 50, 'agendada',  200.00),
(6, 3, 1, '2024-04-12 11:00', 50, 'agendada',  180.00);

-- ------------------------------------------------------------
-- PRONTUARIOS
-- Só para sessões com status 'realizada'
-- ------------------------------------------------------------
INSERT INTO prontuarios (sessao_id, anotacoes) VALUES
(1, 'Paciente relatou melhora no padrão de sono. Manteve rotina de exercicios sugerida na sessao anterior.'),
(2, 'Sessao focada em tecnicas de reestruturacao cognitiva para ansiedade no ambiente de trabalho.'),
(3, 'Primeira sessao de acompanhamento pos-avaliacao inicial. Paciente engajado no processo.'),
(4, 'Trabalhamos questoes relacionadas a autoestima. Paciente demonstrou avanco significativo.'),
(6, 'Sessao com foco em habilidades sociais e regulacao emocional. Uso de recursos ludicos.'),
(7, 'Casal discutiu comunicacao nao violenta. Combinados definidos para a proxima semana.');

-- ------------------------------------------------------------
-- Questão 1 - Subquery
-- Escreva uma query que liste o nome dos pacientes vinculados a convênios com percentual_cobertura maior que 70%.
-- ------------------------------------------------------------
SELECT paciente.nome AS paciente_nome FROM pacientes paciente JOIN convenios convenio ON paciente.convenio_id = convenio.id WHERE convenio.percentual_cobertura > 70;


-- ------------------------------------------------------------
-- Questão 2 — CTE (2 etapas)
-- Usando uma CTE, calcule quantas sessões cada sala teve com status = 'realizada'. Em seguida, na consulta final, mostre apenas a sala (ou salas) com o maior número de sessões realizadas.
-- ------------------------------------------------------------
WITH sessoes_por_sala AS (
    SELECT sala_id, COUNT(*) AS total_realizadas
    FROM sessoes
    WHERE status = 'realizada'
    GROUP BY sala_id
)
SELECT sala.numero, spr.total_realizadas
FROM sessoes_por_sala spr
JOIN salas sala ON sala.id = spr.sala_id
WHERE spr.total_realizadas = (
    SELECT MAX(total_realizadas) FROM sessoes_por_sala
);

-- ------------------------------------------------------------
-- Questão 4 — VIEW
-- Crie uma view chamada vw_agenda_terapeuta que mostre, para sessões com status = 'agendada': nome do terapeuta, nome do paciente, data/hora da sessão e número da sala. Depois, escreva um SELECT usando essa view para mostrar apenas a agenda da terapeuta Ana Souza.
-- ------------------------------------------------------------
CREATE OR REPLACE VIEW vw_agenda_terapeuta AS SELECT
terapeuta.nome AS terapeuta_nome,
paciente.nome AS paciente_nome,
sessao.data_hora AS sessao_data_hora,
sala.numero AS sala_numero
FROM sessoes sessao
JOIN terapeutas terapeuta ON sessao.terapeuta_id = terapeuta.id
JOIN pacientes paciente ON sessao.paciente_id = paciente.id
JOIN salas sala ON sessao.sala_id = sala.id
WHERE sessao.status = 'agendada';

SELECT * FROM vw_agenda_terapeuta WHERE terapeuta_nome = 'Ana Beatriz Souza';