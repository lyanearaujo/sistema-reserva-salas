DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'app_reservas') THEN
        CREATE ROLE app_reservas WITH LOGIN PASSWORD 'jungkook_lindo123';
    END IF;
END $$;

GRANT CONNECT ON DATABASE sistema_reservas TO app_reservas;
GRANT USAGE ON SCHEMA public TO app_reservas;

REVOKE ALL ON ALL TABLES IN SCHEMA public FROM app_reservas;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM app_reservas;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public FROM app_reservas;

GRANT SELECT ON vw_agenda_dia, vw_reservas_usuario, mv_ocupacao_mensal TO app_reservas;
GRANT SELECT ON vw_salas, vw_usuarios TO app_reservas;

GRANT EXECUTE ON FUNCTION criar_reserva(INT, INT, TIMESTAMPTZ, TIMESTAMPTZ, tipo_reserva) TO app_reservas;
GRANT EXECUTE ON FUNCTION cancelar_reserva(INT, INT) TO app_reservas;
GRANT EXECUTE ON FUNCTION taxa_ocupacao_percentual(INT, INT, INT) TO app_reservas;
GRANT EXECUTE ON FUNCTION atualizar_relatorio_ocupacao() TO app_reservas;
