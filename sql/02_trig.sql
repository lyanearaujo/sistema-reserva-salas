-- 02. TRIGGERS

-- I. REGRAS DO NEGÓCIO
CREATE OR REPLACE FUNCTION fn_validar_reserva()
RETURNS TRIGGER AS $$
DECLARE
    v_tipo_user tipo_usuario;
    v_sala_ativa BOOLEAN;
    v_qtd_ativa INT;
    v_limite_max INT;
    v_duracao INTERVAL;
BEGIN
    IF NEW.status = 'ATIVA' THEN

        -- A. impede reservas retroativas na criação
        IF TG_OP = 'INSERT' AND lower(NEW.periodo) < NOW() THEN
            RAISE EXCEPTION '[ERRO] Não é possível criar reservas para datas/horários no passado.';
        END IF;

        -- B. antecedência mínima de 1 dia para reservas
        IF lower(NEW.periodo) < (NOW() + INTERVAL '1 day') THEN
            RAISE EXCEPTION '[ERRO] A antecedência mínima para reservas é de 1 dia.';
        END IF;

        -- C. duração de reservas: mínima 2h e máxima 4h
        v_duracao := upper(NEW.periodo) - lower(NEW.periodo);
        IF v_duracao < INTERVAL '2 hours' OR v_duracao > INTERVAL '4 hours' THEN
            RAISE EXCEPTION '[ERRO] A reserva deve ter no mínimo 2 horas e no máximo 4 horas.';
        END IF;

        -- D. limite de reservas ativas por tipo de usuário
        SELECT tipo INTO v_tipo_user
        FROM usuario
        WHERE id = NEW.usuario_id;

        IF NOT FOUND THEN
            RAISE EXCEPTION '[ERRO] Usuário não encontrado.';
        END IF;

        IF v_tipo_user = 'ALUNO' THEN   
            v_limite_max := 1;
        ELSE
            v_limite_max := 3;
        END IF;

        SELECT COUNT(*) INTO v_qtd_ativa
        FROM reserva
        WHERE usuario_id = NEW.usuario_id
          AND status = 'ATIVA'
          AND upper(periodo) > NOW()
          AND id IS DISTINCT FROM NEW.id;

        IF v_qtd_ativa >= v_limite_max THEN 
            RAISE EXCEPTION '[ERRO] O usuário do tipo % atingiu o limite de reservas permitidas (%).',
                v_tipo_user, v_limite_max;
        END IF;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_validar_reserva
BEFORE INSERT OR UPDATE ON reserva
FOR EACH ROW
EXECUTE FUNCTION fn_validar_reserva();

-- II. AUDITORIA
CREATE OR REPLACE FUNCTION fn_log_reserva()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO log_reserva(reserva_id, operacao, dados_antigos, dados_novos)
        VALUES(NEW.id, 'INSERT', NULL, to_jsonb(NEW));
        RETURN NEW;

    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO log_reserva(reserva_id, operacao, dados_antigos, dados_novos)
        VALUES(NEW.id, 'UPDATE', to_jsonb(OLD), to_jsonb(NEW));
        RETURN NEW;

    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO log_reserva(reserva_id, operacao, dados_antigos, dados_novos)
        VALUES(OLD.id, 'DELETE', to_jsonb(OLD), NULL);
        RETURN OLD;
    END IF;

    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_log_reserva
AFTER INSERT OR UPDATE OR DELETE ON reserva
FOR EACH ROW
EXECUTE FUNCTION fn_log_reserva();

        

