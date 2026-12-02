-- ============================================================
-- BANCO DE PRODUCAO - CONSULTORIO DE PSICOLOGIA
-- 03_seed.sql: dados de teste (todos ficticios)
--
-- Disciplina: Banco de Dados 2
-- Autores:    Carlos Neto e Eduarda Sorrentino
--
-- Idempotente: o TRUNCATE ... RESTART IDENTITY zera as tabelas
-- e os contadores de id, entao rodar de novo gera exatamente os
-- mesmos dados com os mesmos ids (os exercicios dependem disso).
-- ============================================================

BEGIN;

TRUNCATE prontuarios, sessoes, salas, pacientes, terapeutas, convenios
    RESTART IDENTITY CASCADE;

-- ------------------------------------------------------------
-- CONVENIOS (ids 1 a 4)
-- Paciente particular = convenio_id NULL
-- ------------------------------------------------------------
INSERT INTO convenios (nome, percentual_cobertura) VALUES
    ('Unimed',          80.00),
    ('Bradesco Saude',  70.00),
    ('Amil',            60.00),
    ('SulAmerica',      75.00);

-- ------------------------------------------------------------
-- TERAPEUTAS (ids 1 a 4)
-- ------------------------------------------------------------
INSERT INTO terapeutas (nome, crp, especialidade, email, telefone, data_contratacao) VALUES
    ('Ana Beatriz Souza',   '06/12345', 'Terapia Cognitivo-Comportamental', 'ana.souza@consultorio.com',        '(83) 99111-1111', '2022-02-01'),
    ('Carlos Eduardo Lima', '06/23456', 'Psicanalise',                      'carlos.lima@consultorio.com',      '(83) 99222-2222', '2021-06-15'),
    ('Fernanda Ribeiro',    '06/34567', 'Terapia Infantil',                 'fernanda.ribeiro@consultorio.com', '(83) 99333-3333', '2023-01-10'),
    ('Joao Pedro Alves',    '06/45678', 'Terapia de Casal',                 'joao.alves@consultorio.com',       '(83) 99444-4444', '2020-09-20');

-- ------------------------------------------------------------
-- PACIENTES (ids 1 a 8; alguns com convenio, alguns particulares)
-- ------------------------------------------------------------
INSERT INTO pacientes (nome, cpf, data_nascimento, telefone, email, convenio_id, data_cadastro) VALUES
    ('Mariana Costa',    '111.111.111-11', '1995-03-14', '(83) 98111-0001', 'mariana.costa@email.com',    1,    '2024-01-10'),
    ('Pedro Henrique',   '222.222.222-22', '1988-07-22', '(83) 98111-0002', 'pedro.henrique@email.com',   2,    '2024-01-15'),
    ('Juliana Martins',  '333.333.333-33', '2001-11-05', '(83) 98111-0003', 'juliana.martins@email.com',  NULL, '2024-02-01'),
    ('Rafael Souza',     '444.444.444-44', '1979-05-30', '(83) 98111-0004', 'rafael.souza@email.com',     3,    '2024-02-10'),
    ('Camila Fernandes', '555.555.555-55', '1993-09-18', '(83) 98111-0005', 'camila.fernandes@email.com', NULL, '2024-02-20'),
    ('Lucas Oliveira',   '666.666.666-66', '2010-12-01', '(83) 98111-0006', 'lucas.oliveira@email.com',   1,    '2024-03-01'),
    ('Beatriz Almeida',  '777.777.777-77', '1985-04-25', '(83) 98111-0007', 'beatriz.almeida@email.com',  4,    '2024-03-05'),
    ('Gustavo Pereira',  '888.888.888-88', '1998-02-14', '(83) 98111-0008', 'gustavo.pereira@email.com',  2,    '2024-03-12');

-- ------------------------------------------------------------
-- SALAS (ids 1 a 3)
-- ------------------------------------------------------------
INSERT INTO salas (numero, tipo) VALUES
    ('101',      'presencial'),
    ('102',      'presencial'),
    ('ONLINE-1', 'online');

-- ------------------------------------------------------------
-- SESSOES ORIGINAIS (ids 1 a 12) - abril/2024
-- Usadas pelos exercicios de subquery, CTE e view.
-- Correcao: a sessao 5 (Rafael, adulto) estava com a terapeuta
-- infantil (3); agora e com a terapeuta 1, a mesma do plano dele.
-- ------------------------------------------------------------
INSERT INTO sessoes (paciente_id, terapeuta_id, sala_id, data_hora, duracao_minutos, status, valor) VALUES
    (1, 1, 1, '2024-04-02 09:00', 50, 'realizada', 200.00),
    (1, 1, 1, '2024-04-09 09:00', 50, 'realizada', 200.00),
    (2, 2, 2, '2024-04-03 10:00', 50, 'realizada', 220.00),
    (3, 1, 3, '2024-04-03 14:00', 50, 'realizada', 180.00),
    (4, 1, 1, '2024-04-04 08:00', 50, 'falta',       0.00),
    (5, 4, 2, '2024-04-04 16:00', 60, 'realizada', 250.00),
    (6, 3, 1, '2024-04-05 11:00', 50, 'realizada', 180.00),
    (7, 2, 3, '2024-04-05 15:00', 50, 'cancelada',   0.00),
    (8, 1, 1, '2024-04-08 09:00', 50, 'agendada',  200.00),
    (2, 2, 2, '2024-04-10 10:00', 50, 'agendada',  220.00),
    (1, 1, 1, '2024-04-16 09:00', 50, 'agendada',  200.00),
    (6, 3, 1, '2024-04-12 11:00', 50, 'agendada',  180.00);

-- ------------------------------------------------------------
-- PRONTUARIOS DAS SESSOES ORIGINAIS
-- So para sessoes realizadas.
-- Correcao: as notas das sessoes 6 (casal) e 7 (infantil)
-- estavam trocadas.
-- ------------------------------------------------------------
INSERT INTO prontuarios (sessao_id, anotacoes) VALUES
    (1, 'Paciente relatou melhora no padrao de sono. Manteve rotina de exercicios sugerida na sessao anterior.'),
    (2, 'Sessao focada em tecnicas de reestruturacao cognitiva para ansiedade no ambiente de trabalho.'),
    (3, 'Primeira sessao de acompanhamento pos-avaliacao inicial. Paciente engajado no processo.'),
    (4, 'Trabalhamos questoes relacionadas a autoestima. Paciente demonstrou avanco significativo.'),
    (6, 'Casal discutiu comunicacao nao violenta. Combinados definidos para a proxima semana.'),
    (7, 'Sessao com foco em habilidades sociais e regulacao emocional. Uso de recursos ludicos.');

-- ------------------------------------------------------------
-- HISTORICO GERADO (ids 13 em diante) - jan a mar/2024
-- Cada paciente tem um "plano": terapeuta, sala, dia da semana e
-- horario fixos (os mesmos das sessoes de abril). A partir da data
-- de cadastro, gera uma sessao por semana ate 31/03/2024.
--
-- O status e deterministico (sem random()), para que todo mundo
-- que rodar o script obtenha os mesmos numeros:
--   n-esima sessao do paciente com n % 7 = 3 -> falta
--   n % 9 = 5                                -> cancelada
--   demais                                   -> realizada
-- Os planos nao se sobrepoem, entao as restricoes EXCLUDE passam.
-- ------------------------------------------------------------
WITH planos (paciente_id, terapeuta_id, sala_id, dia_semana, hora, duracao, preco) AS (
    VALUES
        (1, 1, 1, 2, TIME '09:00', 50, 200.00),  -- terca
        (2, 2, 2, 3, TIME '10:00', 50, 220.00),  -- quarta
        (3, 1, 3, 3, TIME '14:00', 50, 180.00),  -- quarta, online
        (4, 1, 1, 4, TIME '08:00', 50, 200.00),  -- quinta
        (5, 4, 2, 4, TIME '16:00', 60, 250.00),  -- quinta
        (6, 3, 1, 5, TIME '11:00', 50, 180.00),  -- sexta
        (7, 2, 3, 5, TIME '15:00', 50, 220.00),  -- sexta, online
        (8, 1, 1, 1, TIME '09:00', 50, 200.00)   -- segunda
),
datas AS (
    SELECT
        pl.*,
        dia::date + pl.hora AS data_hora,
        ROW_NUMBER() OVER (PARTITION BY pl.paciente_id ORDER BY dia) AS n
    FROM planos pl
    JOIN pacientes pa ON pa.id = pl.paciente_id
    CROSS JOIN LATERAL generate_series(
        -- primeiro dia da semana do plano depois da data de cadastro
        pa.data_cadastro + ((pl.dia_semana - EXTRACT(ISODOW FROM pa.data_cadastro)::int + 6) % 7) + 1,
        DATE '2024-03-31',
        INTERVAL '7 days'
    ) AS dia
),
com_status AS (
    SELECT
        d.*,
        CASE
            WHEN d.n % 7 = 3 THEN 'falta'
            WHEN d.n % 9 = 5 THEN 'cancelada'
            ELSE 'realizada'
        END AS status
    FROM datas d
)
INSERT INTO sessoes (paciente_id, terapeuta_id, sala_id, data_hora, duracao_minutos, status, valor)
SELECT
    paciente_id,
    terapeuta_id,
    sala_id,
    data_hora,
    duracao,
    status,
    CASE WHEN status = 'realizada' THEN preco ELSE 0.00 END
FROM com_status
ORDER BY data_hora, paciente_id;

-- Prontuario para cada sessao realizada do historico gerado
INSERT INTO prontuarios (sessao_id, anotacoes, data_registro)
SELECT
    s.id,
    'Sessao semanal de acompanhamento. Evolucao registrada conforme plano terapeutico.',
    s.data_hora + s.duracao_minutos * INTERVAL '1 minute'
FROM sessoes s
WHERE s.status = 'realizada'
  AND NOT EXISTS (SELECT 1 FROM prontuarios p WHERE p.sessao_id = s.id)
ORDER BY s.id;

COMMIT;
