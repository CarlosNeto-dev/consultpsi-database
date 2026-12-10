-- Banco de Dados 2 - Projeto Final
-- Autores: Carlos Neto e Eduarda Sorrentino
-- Issue #10: Star schema analytics queries
-- Database: db_consultpsi_hml

-- 1. Qual e a receita mensal por terapeuta?

CREATE OR REPLACE VIEW dw.vw_receita_mensal_terapeuta AS
SELECT
    d.ano,
    d.mes,
    t.terapeuta_sk,
    t.nome AS terapeuta,
    SUM(f.valor_receita) AS receita_total
FROM dw.fato_sessao f
JOIN dw.dim_data d
    ON f.data_sk = d.data_sk
JOIN dw.dim_terapeuta t
    ON f.terapeuta_sk = t.terapeuta_sk
GROUP BY d.ano, d.mes, t.terapeuta_sk, t.nome;

SELECT *
FROM dw.vw_receita_mensal_terapeuta
ORDER BY ano, mes, receita_total DESC;


-- 2. Qual e a receita e o valor coberto por convenio,
-- incluindo atendimentos particulares?

SELECT
    c.nome AS convenio,
    COUNT(*) AS total_sessoes,
    SUM(f.valor_receita) AS receita_total,
    SUM(f.valor_coberto_convenio) AS valor_coberto,
    SUM(f.valor_pago_paciente) AS valor_pago_paciente
FROM dw.fato_sessao f
JOIN dw.dim_convenio c
    ON f.convenio_sk = c.convenio_sk
GROUP BY c.convenio_sk, c.nome
ORDER BY receita_total DESC;


-- 3. Qual e a taxa de faltas por faixa etaria?

SELECT
    p.faixa_etaria,
    COUNT(*) AS total_sessoes,
    COUNT(*) FILTER (
        WHERE s.status = 'falta'
    ) AS total_faltas,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE s.status = 'falta'
        ) / NULLIF(COUNT(*), 0),
        2
    ) AS taxa_faltas_percentual
FROM dw.fato_sessao f
JOIN dw.dim_paciente p
    ON f.paciente_sk = p.paciente_sk
JOIN dw.dim_status s
    ON f.status_sk = s.status_sk
WHERE s.status IN ('realizada', 'falta')
GROUP BY p.faixa_etaria
ORDER BY taxa_faltas_percentual DESC;


-- 4. Quais sao os dias da semana e horarios
-- com maior quantidade de atendimentos realizados?

SELECT
    d.dia_semana,
    d.nome_dia_semana,
    f.hora,
    COUNT(*) AS total_atendimentos
FROM dw.fato_sessao f
JOIN dw.dim_data d
    ON f.data_sk = d.data_sk
JOIN dw.dim_status s
    ON f.status_sk = s.status_sk
WHERE s.status = 'realizada'
GROUP BY d.dia_semana, d.nome_dia_semana, f.hora
ORDER BY total_atendimentos DESC, d.dia_semana, f.hora;


-- 5. Quais terapeutas possuem receita acima da media?

WITH receita_terapeuta AS (
    SELECT
        t.terapeuta_sk,
        t.nome AS terapeuta,
        SUM(f.valor_receita) AS receita_total
    FROM dw.fato_sessao f
    JOIN dw.dim_terapeuta t
        ON f.terapeuta_sk = t.terapeuta_sk
    WHERE t.terapeuta_sk <> 0
    GROUP BY t.terapeuta_sk, t.nome
),
media_receita AS (
    SELECT AVG(receita_total) AS media
    FROM receita_terapeuta
)
SELECT
    r.terapeuta,
    r.receita_total,
    ROUND(m.media, 2) AS media_receita
FROM receita_terapeuta r
CROSS JOIN media_receita m
WHERE r.receita_total > m.media
ORDER BY r.receita_total DESC;