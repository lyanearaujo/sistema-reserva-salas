-- 03. FUNCTIONS

-- I. inserção na tabela de reserva
CREATE OR REPLACE FUNCTION criar_reserva(
    p_usuario_id INT,
    p_sala_id INT,
    p_inicio TIMESTAMPTZ,
    p_fim TIMESTAMPTZ,
    p_tipo tipo_reserva
)
RETURNS INT
SECURITY DEFINER
AS $$
DECLARE
    v_nova_reserva_id INT;
BEGIN
    IF p_inicio IS NULL OR p_fim IS NULL OR p_fim <= p_inicio THEN
        RAISE EXCEPTION '[ERRO] O horário de início da reserva deve ser anterior ao horário de término.';
    END IF;

    IF p_tipo IS NULL THEN
        RAISE EXCEPTION '[ERRO] O tipo de reserva deve ser informado.';
    END IF;

    INSERT INTO reserva(usuario_id, sala_id, periodo, tipo, status)
    VALUES(
        p_usuario_id,
        p_sala_id,
        tstzrange(p_inicio, p_fim, '[)'),
        p_tipo,
        'ATIVA'
    )
    RETURNING id INTO v_nova_reserva_id;

    RETURN v_nova_reserva_id;

EXCEPTION
    WHEN exclusion_violation THEN
        RAISE EXCEPTION '[ERRO] Essa sala já possui uma reserva ativa no período informado.';
    WHEN foreign_key_violation THEN
        RAISE EXCEPTION '[ERRO] Usuário ou sala não existe.';
END;
$$ LANGUAGE plpgsql;


-- II. cancelamento de reserva pelo dono
CREATE OR REPLACE FUNCTION cancelar_reserva(
    p_reserva_id INT,
    p_usuario_id INT
)
RETURNS BOOLEAN
SECURITY DEFINER
AS $$
DECLARE
    v_dono_id INT;
    v_status status_reserva;
BEGIN
    SELECT usuario_id, status
    INTO v_dono_id, v_status
    FROM reserva
    WHERE id = p_reserva_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION '[ERRO] Reserva não encontrada.';
    END IF;

    IF v_dono_id <> p_usuario_id THEN
        RAISE EXCEPTION '[ERRO] O usuário não é o dono da reserva.';
    END IF;

    IF v_status <> 'ATIVA' THEN
        RAISE EXCEPTION '[ERRO] Não é possível cancelar uma reserva com status %.', v_status;
    END IF;

    UPDATE reserva
    SET status = 'CANCELADA'
    WHERE id = p_reserva_id;
    
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;


-- III. calcula percentual de ocupação mensal de uma sala
CREATE OR REPLACE FUNCTION taxa_ocupacao_percentual(
    p_sala_id INT,
    p_mes INT,
    p_ano INT
)
RETURNS NUMERIC(5,2)
SECURITY DEFINER
AS $$
DECLARE
    v_inicio_mes TIMESTAMPTZ;
    v_fim_mes TIMESTAMPTZ;
    v_dias_no_mes INT;
    v_horas_dispo NUMERIC;
    v_horas_reserv NUMERIC;
BEGIN
    IF p_mes < 1 OR p_mes > 12 THEN
        RAISE EXCEPTION '[ERRO] Mês inválido.';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM sala WHERE id = p_sala_id) THEN
        RAISE EXCEPTION '[ERRO] Sala não encontrada.';
    END IF;

    v_inicio_mes := make_timestamptz(p_ano, p_mes, 1, 0, 0, 0);
    v_fim_mes := (v_inicio_mes + INTERVAL '1 month');
    v_dias_no_mes := EXTRACT(DAY FROM (v_fim_mes - INTERVAL '1 day'));

    v_horas_dispo := v_dias_no_mes * 14.0; -- considerando 14h/dia de disponibilidade (08:00 às 22:00)

    SELECT COALESCE(SUM(
        EXTRACT(EPOCH FROM (
            upper(periodo * tstzrange(v_inicio_mes, v_fim_mes, '[)')) -
            lower(periodo * tstzrange(v_inicio_mes, v_fim_mes, '[)'))
        )) / 3600.0
    ), 0)
    INTO v_horas_reserv
    FROM reserva
    WHERE sala_id = p_sala_id
        AND status IN ('ATIVA', 'FINALIZADA')
        AND periodo && tstzrange(v_inicio_mes, v_fim_mes, '[)');

    RETURN ROUND((v_horas_reserv / v_horas_dispo) * 100.0, 2);
END;
$$ LANGUAGE plpgsql;

-- IV. atualiza a materialized view da ocupação mensal
CREATE OR REPLACE FUNCTION atualizar_relatorio_ocupacao()
RETURNS VOID
SECURITY DEFINER
AS $$
BEGIN
    REFRESH MATERIALIZED VIEW mv_ocupacao_mensal;
END;
$$ LANGUAGE plpgsql;