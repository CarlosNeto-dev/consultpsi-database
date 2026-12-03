-- Disciplina: Banco de Dados 2
-- Autores: Carlos Neto e Eduarda Sorrentino
--
-- Questão 2 - CTE (2 etapas)
-- Usando uma CTE, calcule quantas sessões cada sala
-- teve com status = 'realizada'. Em seguida, mostre
-- apenas a sala ou as salas com o maior número
-- de sessões realizadas.

WITH sessoes_por_sala AS (
    SELECT sala_id, COUNT(*) AS total_realizadas
    FROM sessoes
    WHERE status = 'realizada'
      AND sala_id IS NOT NULL
    GROUP BY sala_id
)
SELECT sala.numero, spr.total_realizadas
FROM sessoes_por_sala spr
JOIN salas sala ON sala.id = spr.sala_id
WHERE spr.total_realizadas = (
    SELECT MAX(total_realizadas)
    FROM sessoes_por_sala
);