CREATE OR REPLACE FUNCTION fn_impedir_cancelamento_realizada()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF OLD.status = 'realizada' AND NEW.status = 'cancelada' THEN
        RAISE EXCEPTION 'Não é possível cancelar a sessão %, pois ela já foi realizada.', OLD.id;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_impedir_cancelamento_realizada ON sessoes;

CREATE TRIGGER trg_impedir_cancelamento_realizada
BEFORE UPDATE OF status ON sessoes
FOR EACH ROW
EXECUTE FUNCTION fn_impedir_cancelamento_realizada();

CREATE TABLE IF NOT EXISTS log_trocas_convenio (
    id                SERIAL PRIMARY KEY,
    paciente_id       INT       NOT NULL,
    convenio_anterior INT,
    convenio_novo     INT,
    data_troca        TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE OR REPLACE FUNCTION fn_log_troca_convenio()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    -- IS DISTINCT FROM trata NULL corretamente:
    -- NULL -> 2 ou 2 -> NULL conta como mudança; NULL -> NULL não conta.
    IF OLD.convenio_id IS DISTINCT FROM NEW.convenio_id THEN
        INSERT INTO log_trocas_convenio (paciente_id, convenio_anterior, convenio_novo, data_troca)
        VALUES (NEW.id, OLD.convenio_id, NEW.convenio_id, NOW());
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_log_troca_convenio ON pacientes;

CREATE TRIGGER trg_log_troca_convenio
AFTER UPDATE OF convenio_id ON pacientes
FOR EACH ROW
EXECUTE FUNCTION fn_log_troca_convenio();

CREATE TABLE IF NOT EXISTS log_sessoes_deletadas (
    id            SERIAL PRIMARY KEY,
    sessao_id     INT,
    paciente_id   INT,
    terapeuta_id  INT,
    data_hora     TIMESTAMP,
    valor         NUMERIC(10, 2),
    status        VARCHAR(20),
    data_exclusao TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE OR REPLACE FUNCTION fn_log_sessao_deletada()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO log_sessoes_deletadas
        (sessao_id, paciente_id, terapeuta_id, data_hora, valor, status, data_exclusao)
    VALUES
        (OLD.id, OLD.paciente_id, OLD.terapeuta_id, OLD.data_hora, OLD.valor, OLD.status, NOW());

    RETURN OLD;
END;
$$;

DROP TRIGGER IF EXISTS trg_log_sessao_deletada ON sessoes;

CREATE TRIGGER trg_log_sessao_deletada
AFTER DELETE ON sessoes
FOR EACH ROW
EXECUTE FUNCTION fn_log_sessao_deletada();
