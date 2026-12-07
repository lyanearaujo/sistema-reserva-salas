-- 05. SEED PARA POPULAR COM 10.000 RESERVAS
TRUNCATE TABLE log_reserva, reserva, sala_recurso, sala, recurso, usuario RESTART IDENTITY CASCADE;

-- I. Usuários
INSERT INTO usuario(matricula, nome, email, tipo)
SELECT
    '202' || floor(random() * 7)::INT || LPAD(g::TEXT, 7, '0'),
    'Usuário ' || g,
    'usuario' || g || '@ufpb.br',
    (enum_range(NULL::tipo_usuario))[((g - 1) % 3) + 1]
FROM generate_series(1, 50) AS g;

-- II. Insumos básicos
INSERT INTO recurso(nome)
SELECT unnest(ARRAY[
    'Projetor',
    'Quadro Branco',
    'Microfone',
    'Canetas',
    'Apagador',
    'Computador'
]);

-- III. Salas
INSERT INTO sala(codigo, bloco, tipo, capacidade)

-- laboratórios (01 a 08 - capacidade 50 ou 60)
SELECT
    'LAB-' || LPAD(g::TEXT, 2, '0'),
    'Centro de Informática',
    'LABORATORIO'::tipo_sala,
    (ARRAY[50, 60])[floor(random() * 2) + 1]
FROM generate_series(1, 8) AS g

UNION ALL

-- auditórios (01 e 02 - capacidade 70 ou 80)
SELECT
    'AUD-' || LPAD(g::TEXT, 2, '0'),
    'Centro de Informática',
    'AUDITORIO'::tipo_sala,
    (ARRAY[70, 80])[floor(random() * 2) + 1]
FROM generate_series(1, 2) AS g

UNION ALL

-- salas de aula (101-107, 301-307 - capacidade 25, 40 ou 60)
SELECT
    'CI-' || (andar * 100 + num),
    'Centro de Informática',
    'PADRAO'::tipo_sala,
    (ARRAY[25, 40, 60])[floor(random() * 3) + 1]
FROM unnest(ARRAY[1, 3]) AS andar
CROSS JOIN generate_series(1, 7) AS num;

-- IV. Recursos das salas
-- * salas impares recebem recursos ímpares, e salas pares recebem recursos pares
-- * quantidade de cada recurso: 1 a 5
INSERT INTO sala_recurso(sala_id, recurso_id, quantidade)
SELECT
    s.id,
    r.id,
    (floor(random() * 5) + 1)::INT AS quantidade
FROM sala s
CROSS JOIN recurso r
WHERE (s.id % 2) = (r.id % 2);

-- * disabilita triggers para regras não atrapalharem o seed (antecedência)
ALTER TABLE reserva DISABLE TRIGGER ALL;

-- V. Reservas aleatórias (10.000 registros)
INSERT INTO reserva (usuario_id, sala_id, periodo, tipo, status)
SELECT
    (floor(random() * (SELECT MAX(id) FROM usuario)) + 1)::INT,
    (floor(random() * (SELECT MAX(id) FROM sala)) + 1)::INT,
    tstzrange(slot_inicio, slot_inicio + ((floor(random() * 2) + 2) || ' hours')::INTERVAL, '[)'),
    (enum_range(NULL::tipo_reserva))[floor(random() * array_length(enum_range(NULL::tipo_reserva), 1)) + 1],
    CASE
        WHEN random() < 0.85 THEN 'FINALIZADA'
        ELSE 'CANCELADA'
    END::status_reserva
FROM (
    SELECT
        date_trunc('day', NOW() - INTERVAL '3800 days')
        + ((g / 4) || ' days')::INTERVAL
        + (((g % 4) * 4 + 8) || ' hours')::INTERVAL AS slot_inicio
    FROM generate_series(1, 15000) AS g
) slots;

ALTER TABLE reserva ENABLE TRIGGER ALL;

-- Atualiza a Materialized View
REFRESH MATERIALIZED VIEW mv_ocupacao_mensal;