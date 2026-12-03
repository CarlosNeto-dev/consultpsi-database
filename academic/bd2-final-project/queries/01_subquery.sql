-- Disciplina: Banco de Dados 2
-- Autores: Carlos Neto e Eduarda Sorrentino
--
-- Questão 1 - Subquery
-- Escreva uma query que liste o nome dos pacientes
-- vinculados a convênios com percentual_cobertura
-- maior que 70%.

SELECT paciente.nome AS paciente_nome
FROM pacientes paciente
WHERE paciente.convenio_id IN (
    SELECT convenio.id
    FROM convenios convenio
    WHERE convenio.percentual_cobertura > 70
);