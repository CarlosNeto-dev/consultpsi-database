-- Disciplina: Banco de Dados 2
-- Autores: Carlos Neto e Eduarda Sorrentino
--
-- Questão 4 - VIEW
-- Crie uma view chamada vw_agenda_terapeuta que
-- mostre as sessões agendadas, com nome do terapeuta,
-- nome do paciente, data/hora e número da sala.
-- Exiba a agenda da terapeuta Ana Souza.

CREATE OR REPLACE VIEW vw_agenda_terapeuta AS
SELECT
    terapeuta.nome AS terapeuta_nome,
    paciente.nome AS paciente_nome,
    sessao.data_hora AS sessao_data_hora,
    sala.numero AS sala_numero
FROM sessoes sessao
JOIN terapeutas terapeuta
    ON sessao.terapeuta_id = terapeuta.id
JOIN pacientes paciente
    ON sessao.paciente_id = paciente.id
LEFT JOIN salas sala
    ON sessao.sala_id = sala.id
WHERE sessao.status = 'agendada';

SELECT *
FROM vw_agenda_terapeuta
WHERE terapeuta_nome = 'Ana Beatriz Souza'
ORDER BY sessao_data_hora;