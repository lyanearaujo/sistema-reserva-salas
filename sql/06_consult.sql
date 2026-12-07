-- 06. CONSÚLTAS ANALÍTICAS

-- I. join + group by + having
\echo '\n=== [1] SALAS MAIS DEMANDADAS (JOIN + GROUP BY + HAVING > 520) ==='
SELECT
    s.codigo AS sala,
    s.tipo,
    COUNT(r.id) AS total_reservas,
    ROUND(AVG(EXTRACT(EPOCH FROM (upper(r.periodo) - lower(r.periodo))) / 3600.0)::NUMERIC, 2) AS media_horas
FROM reserva r
JOIN sala s ON s.id = r.sala_id
WHERE r.status IN ('ATIVA', 'FINALIZADA')
GROUP BY s.id, s.codigo, s.tipo
HAVING COUNT(r.id) > 520
ORDER BY total_reservas DESC;

-- II. subconsulta
\echo '\n=== [2] USUÁRIOS ACIMA DA MÉDIA DE RESERVAS (SUBCONSULTA) ==='
SELECT
    u.matricula,
    u.nome,
    u.tipo AS perfil,
    COUNT(r.id) AS total_reservas
FROM usuario u
JOIN reserva r ON r.usuario_id = u.id
GROUP BY u.id, u.matricula, u.nome, u.tipo
HAVING COUNT(r.id) > (
    SELECT AVG(qtd) FROM (SELECT COUNT(*) AS qtd FROM reserva GROUP BY usuario_id) sub
)
ORDER BY total_reservas DESC
LIMIT 10;

-- III. cte / with
\echo '\n=== [3] TAXA DE CANCELAMENTO POR TIPO DE ESPAÇO (CTE / WITH) ==='
WITH resumo AS (
    SELECT
        s.tipo,
        COUNT(*) AS total_solicitacoes,
        COUNT(*) FILTER (WHERE r.status = 'CANCELADA') AS canceladas
    FROM reserva r
    JOIN sala s ON s.id = r.sala_id
    GROUP BY s.tipo
)
SELECT
    tipo,
    total_solicitacoes,
    canceladas,
    ROUND((canceladas::NUMERIC / total_solicitacoes) * 100, 2) AS taxa_cancelamento_pct
FROM resumo
ORDER BY taxa_cancelamento_pct DESC;

-- IV. window function - rank
\echo '\n=== [4] RANKING DE OCUPAÇÃO POR TIPO DE SALA (WINDOW FUNCTION) ==='
SELECT
    s.tipo,
    s.codigo AS sala,
    COUNT(r.id) AS total_reservas,
    RANK() OVER (PARTITION BY s.tipo ORDER BY COUNT(r.id) DESC) AS ranking
FROM reserva r
JOIN sala s ON s.id = r.sala_id
WHERE r.status IN ('ATIVA', 'FINALIZADA')
GROUP BY s.id, s.tipo, s.codigo;

-- V. multi-join
\echo '\n=== [5] EQUIPAMENTOS E RESERVAS POR LABORATÓRIO (MULTI-JOIN SEM DUPLICAÇÃO) ==='
SELECT
    s.codigo AS laboratorio,
    s.capacidade,
    COALESCE(rec.total_equipamentos, 0) AS total_equipamentos,
    COUNT(r.id) AS total_reservas
FROM sala s
LEFT JOIN (
    SELECT sala_id, SUM(quantidade) AS total_equipamentos
    FROM sala_recurso
    GROUP BY sala_id
) rec ON rec.sala_id = s.id
LEFT JOIN reserva r ON r.sala_id = s.id
WHERE s.tipo = 'LABORATORIO'
GROUP BY s.id, s.codigo, s.capacidade, rec.total_equipamentos
ORDER BY total_reservas DESC;