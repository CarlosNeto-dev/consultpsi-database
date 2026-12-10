-- ============================================================
-- BANCO DE HOMOLOGACAO (DATA WAREHOUSE) - CONSULTORIO
-- 05_load_procedures.sql: stored procedures de carga (ETL)
--
-- Disciplina: Banco de Dados 2
-- Autores:    Carlos Neto e Eduarda Sorrentino
-- Banco:      db_consultpsi_hml
--
-- Le as views de staging (schema stg) e grava no modelo estrela
-- (schema dw: dimensoes e fato, criadas em 02 e 03).
--
-- Estrategia: UPSERT (INSERT ... ON CONFLICT ... DO UPDATE) pela
-- chave natural. Rodar a carga de novo atualiza o que mudou e nao
-- duplica nada. Dimensoes em SCD tipo 1 (sobrescreve o atributo,
-- sem guardar historico).
--
-- Membros "desconhecidos" (chave substituta 0):
--   dim_convenio 0 = 'Particular' (paciente sem convenio)
--   dim_sala     0 = 'Sem sala'   (sessao sem sala definida)
--
-- Uso: CALL dw.carregar_dw();
-- ============================================================

-- ------------------------------------------------------------
-- dim_data: um dia por linha no intervalo pedido.
-- data_sk no formato AAAAMMDD (chave "inteligente" e legivel).
-- Nomes em portugues por array, sem depender do locale do servidor.
-- ------------------------------------------------------------
CREATE OR REPLACE PROCEDURE dw.carregar_dim_data(p_inicio DATE, p_fim DATE)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO dw.dim_data (
        data_sk, data, ano, trimestre, mes, nome_mes,
        dia, dia_semana, nome_dia_semana, fim_de_semana
    )
    SELECT
        to_char(d, 'YYYYMMDD')::int,
        d::date,
        EXTRACT(YEAR    FROM d)::int,
        EXTRACT(QUARTER FROM d)::int,
        EXTRACT(MONTH   FROM d)::int,
        (ARRAY['Janeiro','Fevereiro','Marco','Abril','Maio','Junho','Julho',
               'Agosto','Setembro','Outubro','Novembro','Dezembro'])[EXTRACT(MONTH FROM d)::int],
        EXTRACT(DAY     FROM d)::int,
        EXTRACT(ISODOW  FROM d)::int,
        (ARRAY['Segunda','Terca','Quarta','Quinta','Sexta','Sabado','Domingo'])[EXTRACT(ISODOW FROM d)::int],
        EXTRACT(ISODOW  FROM d) IN (6, 7)
    FROM generate_series(p_inicio, p_fim, INTERVAL '1 day') AS g(d)
    ON CONFLICT (data_sk) DO NOTHING;
END;
$$;

-- ------------------------------------------------------------
-- Dimensoes de cadastro (SCD tipo 1)
-- ------------------------------------------------------------
CREATE OR REPLACE PROCEDURE dw.carregar_dimensoes()
LANGUAGE plpgsql
AS $$
BEGIN
    -- Membros desconhecidos (chave substituta 0)
    INSERT INTO dw.dim_convenio (convenio_sk, convenio_id, nome, percentual_cobertura)
    VALUES (0, NULL, 'Particular', 0.00)
    ON CONFLICT (convenio_sk) DO NOTHING;

    INSERT INTO dw.dim_sala (sala_sk, sala_id, numero, tipo)
    VALUES (0, NULL, 'N/A', 'sem sala')
    ON CONFLICT (sala_sk) DO NOTHING;

    INSERT INTO dw.dim_convenio (convenio_id, nome, percentual_cobertura)
    SELECT convenio_id, nome, percentual_cobertura
    FROM stg.vw_convenio
    ON CONFLICT (convenio_id) DO UPDATE
        SET nome                 = EXCLUDED.nome,
            percentual_cobertura = EXCLUDED.percentual_cobertura;

    INSERT INTO dw.dim_terapeuta (terapeuta_id, nome, especialidade, data_contratacao)
    SELECT terapeuta_id, nome, especialidade, data_contratacao
    FROM stg.vw_terapeuta
    ON CONFLICT (terapeuta_id) DO UPDATE
        SET nome             = EXCLUDED.nome,
            especialidade    = EXCLUDED.especialidade,
            data_contratacao = EXCLUDED.data_contratacao;

    INSERT INTO dw.dim_paciente (paciente_id, faixa_etaria, data_cadastro)
    SELECT paciente_id, faixa_etaria, data_cadastro
    FROM stg.vw_paciente
    ON CONFLICT (paciente_id) DO UPDATE
        SET faixa_etaria  = EXCLUDED.faixa_etaria,
            data_cadastro = EXCLUDED.data_cadastro;

    INSERT INTO dw.dim_sala (sala_id, numero, tipo)
    SELECT sala_id, numero, tipo
    FROM stg.vw_sala
    ON CONFLICT (sala_id) DO UPDATE
        SET numero = EXCLUDED.numero,
            tipo   = EXCLUDED.tipo;

    INSERT INTO dw.dim_status (status, gera_receita)
    SELECT DISTINCT status, status = 'realizada'
    FROM stg.vw_sessao
    ON CONFLICT (status) DO UPDATE
        SET gera_receita = EXCLUDED.gera_receita;
END;
$$;

-- ------------------------------------------------------------
-- Fato: troca cada chave natural pela chave substituta da
-- dimensao. Sala ou convenio ausentes caem no membro 0.
-- ------------------------------------------------------------
CREATE OR REPLACE PROCEDURE dw.carregar_fato_sessao()
LANGUAGE plpgsql
AS $$
DECLARE
    v_linhas INTEGER;
BEGIN
    INSERT INTO dw.fato_sessao (
        sessao_id, data_sk, paciente_sk, terapeuta_sk, sala_sk, convenio_sk, status_sk,
        hora, duracao_minutos, valor, valor_receita, valor_coberto_convenio,
        valor_pago_paciente, carregado_em
    )
    SELECT
        s.sessao_id,
        dd.data_sk,
        dp.paciente_sk,
        dt.terapeuta_sk,
        COALESCE(ds.sala_sk, 0),
        COALESCE(dc.convenio_sk, 0),
        dst.status_sk,
        s.hora,
        s.duracao_minutos,
        s.valor,
        s.valor_receita,
        s.valor_coberto_convenio,
        s.valor_receita - s.valor_coberto_convenio,
        now()
    FROM stg.vw_sessao s
    JOIN dw.dim_data       dd  ON dd.data          = s.data
    JOIN dw.dim_paciente   dp  ON dp.paciente_id   = s.paciente_id
    JOIN dw.dim_terapeuta  dt  ON dt.terapeuta_id  = s.terapeuta_id
    JOIN dw.dim_status     dst ON dst.status       = s.status
    LEFT JOIN dw.dim_sala      ds ON ds.sala_id     = s.sala_id
    LEFT JOIN dw.dim_convenio  dc ON dc.convenio_id = s.convenio_id
    ON CONFLICT (sessao_id) DO UPDATE
        SET data_sk                = EXCLUDED.data_sk,
            paciente_sk            = EXCLUDED.paciente_sk,
            terapeuta_sk           = EXCLUDED.terapeuta_sk,
            sala_sk                = EXCLUDED.sala_sk,
            convenio_sk            = EXCLUDED.convenio_sk,
            status_sk              = EXCLUDED.status_sk,
            hora                   = EXCLUDED.hora,
            duracao_minutos        = EXCLUDED.duracao_minutos,
            valor                  = EXCLUDED.valor,
            valor_receita          = EXCLUDED.valor_receita,
            valor_coberto_convenio = EXCLUDED.valor_coberto_convenio,
            valor_pago_paciente    = EXCLUDED.valor_pago_paciente,
            carregado_em           = EXCLUDED.carregado_em;

    GET DIAGNOSTICS v_linhas = ROW_COUNT;
    RAISE NOTICE 'fato_sessao: % linhas inseridas ou atualizadas', v_linhas;
END;
$$;

-- ------------------------------------------------------------
-- Orquestra a carga completa, na ordem certa:
-- calendario -> dimensoes -> fato.
-- ------------------------------------------------------------
CREATE OR REPLACE PROCEDURE dw.carregar_dw()
LANGUAGE plpgsql
AS $$
DECLARE
    v_inicio DATE;
    v_fim    DATE;
BEGIN
    SELECT min(data), max(data) INTO v_inicio, v_fim FROM stg.vw_sessao;

    IF v_inicio IS NULL THEN
        RAISE NOTICE 'Nenhuma sessao na producao: nada a carregar.';
        RETURN;
    END IF;

    CALL dw.carregar_dim_data(v_inicio, v_fim);
    CALL dw.carregar_dimensoes();
    CALL dw.carregar_fato_sessao();
END;
$$;
