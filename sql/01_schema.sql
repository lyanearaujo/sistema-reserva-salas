-- 01. ESTRUTURA DO BANCO DE DADOS

DROP TABLE IF EXISTS usuario, sala, recurso, sala_recurso, reserva, log_reserva CASCADE;
DROP TYPE IF EXISTS tipo_usuario, tipo_sala, status_reserva, tipo_reserva CASCADE;
DROP DOMAIN IF EXISTS email_valido CASCADE;

CREATE EXTENSION IF NOT EXISTS btree_gist;

CREATE TYPE tipo_usuario AS ENUM('ALUNO', 'PROFESSOR', 'SERVIDOR');
CREATE TYPE tipo_sala AS ENUM('PADRAO', 'LABORATORIO', 'AUDITORIO');
CREATE TYPE status_reserva AS ENUM('ATIVA', 'CANCELADA', 'FINALIZADA');
CREATE TYPE tipo_reserva AS ENUM('AULA', 'EVENTO', 'MONITORIA', 'OUTRO');

CREATE DOMAIN email_valido AS VARCHAR(150) CHECK(VALUE ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$');

CREATE TABLE usuario(
    id SERIAL PRIMARY KEY,
    matricula VARCHAR(20) UNIQUE NOT NULL,
    nome VARCHAR(120) NOT NULL,
    email email_valido UNIQUE NOT NULL,
    tipo tipo_usuario NOT NULL
);

CREATE TABLE sala(
    id SERIAL PRIMARY KEY,
    codigo VARCHAR(20) UNIQUE NOT NULL,
    bloco VARCHAR(100) NOT NULL,
    tipo tipo_sala NOT NULL,
    capacidade INT NOT NULL CHECK(capacidade > 0)
);

CREATE TABLE recurso(
    id SERIAL PRIMARY KEY,
    nome VARCHAR(120) NOT NULL
);

CREATE TABLE sala_recurso(
    sala_id INT NOT NULL REFERENCES sala(id) ON DELETE CASCADE,
    recurso_id INT NOT NULL REFERENCES recurso(id) ON DELETE CASCADE,
    quantidade INT NOT NULL DEFAULT 1 CHECK(quantidade > 0),
    PRIMARY KEY(sala_id, recurso_id)
);

CREATE TABLE reserva(
    id SERIAL PRIMARY KEY,
    usuario_id INT NOT NULL REFERENCES usuario(id) ON DELETE RESTRICT,
    sala_id INT NOT NULL REFERENCES sala(id) ON DELETE RESTRICT,
    periodo TSTZRANGE NOT NULL,
    tipo tipo_reserva NOT NULL,
    status status_reserva NOT NULL DEFAULT 'ATIVA',

    -- A. checa se o período é válido
    CONSTRAINT periodo_valido CHECK(
        NOT isempty(periodo) AND lower(periodo) < upper(periodo)
    ),

    -- B. impede sobreposição de reservas ativas na mesma sala
    CONSTRAINT sem_conflito EXCLUDE USING GIST(
        sala_id WITH =,
        periodo WITH &&
    ) WHERE(status = 'ATIVA')
);

CREATE TABLE log_reserva(
    id SERIAL PRIMARY KEY,
    reserva_id INT NOT NULL,
    operacao VARCHAR(20) NOT NULL,
    usuario_bd NAME NOT NULL DEFAULT CURRENT_USER,
    registro TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    dados_antigos JSONB,
    dados_novos JSONB 
);