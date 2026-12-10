
-- Banco de Dados 2 - Projeto Final
-- Autores: Carlos Neto e Eduarda Sorrentino
-- Issue #5: Audit trigger on prontuarios

-- 1. Tabela de auditoria dos prontuarios
CREATE TABLE IF NOT EXISTS prontuarios_auditoria (
    id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    prontuario_id INTEGER NOT NULL,
    operacao VARCHAR(10) NOT NULL
        CHECK (operacao IN ('INSERT', 'UPDATE', 'DELETE')),
    usuario TEXT NOT NULL DEFAULT CURRENT_USER,
    data_hora TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    anotacoes_antigas TEXT,
    anotacoes_novas TEXT
);

-- 2. Funcao de auditoria
CREATE OR REPLACE FUNCTION fn_auditar_prontuarios()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO prontuarios_auditoria (
            prontuario_id, operacao,
            anotacoes_antigas, anotacoes_novas
        )
        VALUES (
            NEW.id, TG_OP,
            NULL, NEW.anotacoes
        );

        RETURN NEW;

    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO prontuarios_auditoria (
            prontuario_id, operacao,
            anotacoes_antigas, anotacoes_novas
        )
        VALUES (
            NEW.id, TG_OP,
            OLD.anotacoes, NEW.anotacoes
        );

        RETURN NEW;

    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO prontuarios_auditoria (
            prontuario_id, operacao,
            anotacoes_antigas, anotacoes_novas
        )
        VALUES (
            OLD.id, TG_OP,
            OLD.anotacoes, NULL
        );

        RETURN OLD;
    END IF;

    RETURN NULL;
END;
$$;

-- 3. Trigger de auditoria
CREATE OR REPLACE TRIGGER trg_auditar_prontuarios
AFTER INSERT OR UPDATE OR DELETE
ON prontuarios
FOR EACH ROW
EXECUTE FUNCTION fn_auditar_prontuarios();

-- 4. Bonus: validar o status da sessao
CREATE OR REPLACE FUNCTION fn_validar_sessao_prontuario()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM sessoes
        WHERE id = NEW.sessao_id
          AND status = 'realizada'
    ) THEN
        RAISE EXCEPTION
            'Prontuarios somente podem ser cadastrados para sessoes realizadas.';
    END IF;

    RETURN NEW;
END;
$$;

-- 5. Trigger de validacao
CREATE OR REPLACE TRIGGER trg_validar_sessao_prontuario
BEFORE INSERT
ON prontuarios
FOR EACH ROW
EXECUTE FUNCTION fn_validar_sessao_prontuario();
