-- 07. DESEMPENHO

DROP INDEX IF EXISTS idx_reserva_usuario_status, idx_reserva_periodo_gist;
ANALYZE reserva;

-- I. antes
\echo '\n[ANTES]'


\echo '\nI. Busca por usuário/status'
EXPLAIN ANALYZE
SELECT id, sala_id, periodo
FROM reserva
WHERE usuario_id = 15 AND status = 'FINALIZADA';

\echo '\nII. Busca por sobreposição de data'
EXPLAIN ANALYZE
SELECT id, sala_id
FROM reserva
WHERE periodo && tstzrange('2024-06-01 00:00-03', '2024-06-30 23:59-03', '[)');

-- II. 2 índices
\echo '\n[CRIANDO INDICES]'
CREATE INDEX idx_reserva_usuario_status ON reserva (usuario_id, status);
CREATE INDEX idx_reserva_periodo_gist ON reserva USING GIST (periodo);
ANALYZE reserva;

-- III. depois
\echo '\n[DEPOIS]'

\echo '\nI. Busca por usuário/status'
EXPLAIN ANALYZE
SELECT id, sala_id, periodo
FROM reserva
WHERE usuario_id = 15 AND status = 'FINALIZADA';

\echo '\nII. Busca por sobreposição de data'
EXPLAIN ANALYZE
SELECT id, sala_id
FROM reserva
WHERE periodo && tstzrange('2024-06-01 00:00-03', '2024-06-30 23:59-03', '[)');