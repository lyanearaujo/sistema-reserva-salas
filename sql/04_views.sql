CREATE OR REPLACE VIEW vw_agenda_dia AS
SELECT
    r.id AS reserva_id,
    r.status,
    r.tipo,
    s.id AS sala_id,
    s.codigo AS sala_codigo,
    s.bloco AS sala_bloco,
    s.tipo AS sala_tipo,
    DATE(lower(r.periodo) AT TIME ZONE 'America/Fortaleza') AS data_reserva,
    to_char(lower(r.periodo) AT TIME ZONE 'America/Fortaleza', 'HH24:MI') AS hora_inicio,
    to_char(upper(r.periodo) AT TIME ZONE 'America/Fortaleza', 'HH24:MI') AS hora_fim,
    u.nome AS user_nome,
    u.tipo AS user_tipo
FROM reserva r
JOIN sala s ON r.sala_id = s.id
JOIN usuario u ON r.usuario_id = u.id
WHERE r.status = 'ATIVA'
ORDER BY data_reserva, hora_inicio;

CREATE OR REPLACE VIEW vw_reservas_usuario AS
SELECT
    r.id AS reserva_id,
    r.tipo,
    r.status,
    u.id AS usuario_id,
    u.nome AS user_nome,
    u.tipo AS user_tipo,
    s.codigo AS sala_codigo,
    s.bloco AS sala_bloco,
    s.tipo AS sala_tipo,
    lower(r.periodo) AS inicio,
    upper(r.periodo) AS fim,
    ROUND(EXTRACT(EPOCH FROM (upper(r.periodo) - lower(r.periodo))) / 3600.0, 1) AS duracao_horas
FROM reserva r
JOIN usuario u ON r.usuario_id = u.id
JOIN sala s ON r.sala_id = s.id
ORDER BY lower(r.periodo) DESC;

DROP MATERIALIZED VIEW IF EXISTS mv_ocupacao_mensal;

CREATE MATERIALIZED VIEW mv_ocupacao_mensal AS
SELECT
    s.id AS sala_id,
    s.codigo AS sala_codigo,
    s.bloco AS sala_bloco,
    s.tipo AS sala_tipo,
    EXTRACT(YEAR FROM lower(r.periodo))::INT AS ano,
    EXTRACT(MONTH FROM lower(r.periodo))::INT AS mes,
    COUNT(r.id) AS total_reservas,
    ROUND(
        SUM(EXTRACT(EPOCH FROM (upper(r.periodo) - lower(r.periodo))) / 3600.0)::NUMERIC,
        2
    ) AS total_horas_ocupadas,
    taxa_ocupacao_percentual(
        s.id,
        EXTRACT(MONTH FROM lower(r.periodo))::INT,
        EXTRACT(YEAR FROM lower(r.periodo))::INT
    ) AS taxa_ocupacao_percentual
FROM reserva r
JOIN sala s ON r.sala_id = s.id
WHERE r.status IN ('ATIVA', 'FINALIZADA')
GROUP BY
    s.id,
    s.codigo,
    s.bloco,
    s.tipo,
    EXTRACT(YEAR FROM lower(r.periodo)),
    EXTRACT(MONTH FROM lower(r.periodo))
ORDER BY ano DESC, mes DESC, total_horas_ocupadas DESC;

CREATE UNIQUE INDEX idx_mv_ocupacao_unica
ON mv_ocupacao_mensal(sala_id, ano, mes);

CREATE OR REPLACE VIEW vw_salas AS
SELECT id, codigo, bloco, tipo, capacidade
FROM sala
ORDER BY codigo;

CREATE OR REPLACE VIEW vw_usuarios AS
SELECT id, matricula, nome, email, tipo
FROM usuario
ORDER BY nome;