import os
import psycopg

DB_CONFIG = {
    "host": "localhost",
    "dbname": "sistema_reservas",
    "user": "app_reservas",
    "password": "jungkook_lindo123",
}

# Cores ANSI leves para destaque visual no terminal
RESET = "\033[0m"
BOLD = "\033[1m"
CYAN = "\033[96m"
GREEN = "\033[92m"
RED = "\033[91m"
YELLOW = "\033[93m"
DIM = "\033[2m"


def conectar():
    return psycopg.connect(**DB_CONFIG, autocommit=True)


def limpar_tela():
    os.system("clear" if os.name == "posix" else "cls")


def titulo(texto):
    print(f"\n{CYAN}{BOLD}┌{'─' * 58}┐{RESET}")
    print(f"{CYAN}{BOLD}│ {texto:<56} │{RESET}")
    print(f"{CYAN}{BOLD}└{'─' * 58}┘{RESET}")


def mostrar_salas_compacto(cur):
    cur.execute("SELECT id, codigo, tipo, capacidade FROM vw_salas;")
    salas = cur.fetchall()

    print(f"\n{BOLD}Salas Disponíveis (ID | Código | Tipo | Cap.):{RESET}")
    colunas = 3
    linhas = (len(salas) + colunas - 1) // colunas

    for r in range(linhas):
        partes = []
        for c in range(colunas):
            idx = r + c * linhas
            if idx < len(salas):
                s_id, cod, tipo, cap = salas[idx]
                abrev = {"PADRAO": "PAD", "LABORATORIO": "LAB", "AUDITORIO": "AUD"}.get(tipo, tipo[:3])
                partes.append(f"{CYAN}[{s_id:>2}]{RESET} {cod:<6} {DIM}({abrev}/{cap:>2}){RESET}")
        print("   ".join(partes))


def resolver_sala_id(cur, entrada):
    entrada = entrada.strip().upper()
    if entrada.isdigit():
        return int(entrada)
    cur.execute("SELECT id FROM vw_salas WHERE UPPER(codigo) = %s;", (entrada,))
    row = cur.fetchone()
    if not row:
        raise ValueError(f"Sala '{entrada}' não encontrada.")
    return row[0]


def selecionar_usuario(cur):
    termo = input(f"\n{BOLD}Buscar usuário (matrícula ou nome):{RESET} ").strip()
    cur.execute(
        """
        SELECT id, matricula, nome, tipo
        FROM vw_usuarios
        WHERE matricula ILIKE %s OR nome ILIKE %s
        LIMIT 10;
        """,
        (f"%{termo}%", f"%{termo}%"),
    )
    usuarios = cur.fetchall()
    if not usuarios:
        print(f"{RED}[ERRO] Nenhum usuário encontrado.{RESET}")
        return None

    if len(usuarios) == 1:
        u_id, mat, nome, tipo = usuarios[0]
        print(f"{GREEN}→ Selecionado:{RESET} [{u_id}] {nome} | Mat: {mat} ({tipo})")
        return u_id

    print(f"\n{BOLD}{'ID':>4} │ {'Matrícula':<12} │ {'Nome':<20} │ {'Perfil'}{RESET}")
    print("─" * 52)
    for u_id, mat, nome, tipo in usuarios:
        print(f"{u_id:>4} │ {mat:<12} │ {nome:<20} │ {tipo}")

    return int(input(f"\n{BOLD}ID do usuário:{RESET} ").strip())


def listar_agenda_dia():
    titulo("AGENDA DIÁRIA POR SALA")
    try:
        with conectar() as conn, conn.cursor() as cur:
            mostrar_salas_compacto(cur)
            sala_in = input(f"\n{BOLD}Sala (ID ou Código, ex: CI-107):{RESET} ")
            sala_id = resolver_sala_id(cur, sala_in)
            data_str = input(f"{BOLD}Data (AAAA-MM-DD):{RESET} ").strip()

            cur.execute(
                """
                SELECT reserva_id, sala_codigo, hora_inicio, hora_fim, tipo, user_nome, user_tipo
                FROM vw_agenda_dia
                WHERE sala_id = %s AND data_reserva = %s
                ORDER BY hora_inicio;
                """,
                (sala_id, data_str),
            )
            linhas = cur.fetchall()

        print(f"\n{BOLD}Agenda do dia {data_str}:{RESET}")
        if not linhas:
            print(f"{YELLOW}Nenhuma reserva ativa encontrada para esta sala.{RESET}")
            return

        print(f"{BOLD}{'ID':>6} │ {'Sala':<7} │ {'Horário':<13} │ {'Tipo':<10} │ {'Solicitante'}{RESET}")
        print("─" * 66)
        for r_id, cod, inicio, fim, tipo, nome, perfil in linhas:
            print(f"#{r_id:<5} │ {cod:<7} │ {inicio} - {fim} │ {tipo:<10} │ {nome} ({perfil})")

    except (ValueError, psycopg.Error) as e:
        print(f"\n{RED}[ERRO] {e}{RESET}")


def criar_reserva():
    titulo("NOVA RESERVA")
    try:
        with conectar() as conn, conn.cursor() as cur:
            usuario_id = selecionar_usuario(cur)
            if not usuario_id:
                return

            mostrar_salas_compacto(cur)
            sala_id = resolver_sala_id(cur, input(f"\n{BOLD}Sala (ID ou Código):{RESET} "))

            data_str = input(f"{BOLD}Data (AAAA-MM-DD):{RESET} ").strip()
            hora_ini = input(f"{BOLD}Hora início (HH:MM):{RESET} ").strip()
            duracao = int(input(f"{BOLD}Duração em horas (2, 3 ou 4):{RESET} ").strip())

            tipos = ["AULA", "EVENTO", "MONITORIA", "OUTRO"]
            print(f"{DIM}Tipos: [1] AULA  [2] EVENTO  [3] MONITORIA  [4] OUTRO{RESET}")
            tipo = tipos[int(input(f"{BOLD}Tipo (1-4):{RESET} ").strip()) - 1]

            inicio_ts = f"{data_str} {hora_ini}:00-03"
            cur.execute(
                """
                SELECT criar_reserva(
                    %s, %s, %s::timestamptz,
                    (%s::timestamptz + (%s || ' hours')::interval),
                    %s::tipo_reserva
                );
                """,
                (usuario_id, sala_id, inicio_ts, inicio_ts, duracao, tipo),
            )
            novo_id = cur.fetchone()[0]
            print(f"\n{GREEN}{BOLD}[SUCESSO] Reserva #{novo_id} registrada com sucesso!{RESET}")

    except psycopg.Error as e:
        msg = e.diag.message_primary if e.diag and e.diag.message_primary else str(e)
        print(f"\n{RED}{BOLD}{msg}{RESET}")
    except (ValueError, IndexError) as e:
        print(f"\n{RED}[ERRO] Entrada inválida: {e}{RESET}")


def cancelar_reserva():
    titulo("CANCELAR RESERVA")
    try:
        with conectar() as conn, conn.cursor() as cur:
            usuario_id = selecionar_usuario(cur)
            if not usuario_id:
                return

            cur.execute(
                """
                SELECT reserva_id, sala_codigo,
                       to_char(inicio AT TIME ZONE 'America/Fortaleza', 'DD/MM/YYYY HH24:MI'),
                       duracao_horas, tipo
                FROM vw_reservas_usuario
                WHERE usuario_id = %s AND status = 'ATIVA'
                ORDER BY inicio;
                """,
                (usuario_id,),
            )
            ativas = cur.fetchall()

            if not ativas:
                print(f"\n{YELLOW}Este usuário não possui reservas ativas para cancelar.{RESET}")
                return

            print(f"\n{BOLD}{'ID':>6} │ {'Sala':<7} │ {'Início':<16} │ {'Duração':<7} │ {'Tipo'}{RESET}")
            print("─" * 56)
            for r_id, cod, ini, dur, tipo in ativas:
                print(f"#{r_id:<5} │ {cod:<7} │ {ini:<16} │ {dur:<6}h │ {tipo}")

            reserva_id = int(input(f"\n{BOLD}ID da reserva a cancelar:{RESET} ").strip())
            cur.execute("SELECT cancelar_reserva(%s, %s);", (reserva_id, usuario_id))
            print(f"\n{GREEN}{BOLD}[SUCESSO] Reserva #{reserva_id} cancelada!{RESET}")

    except psycopg.Error as e:
        msg = e.diag.message_primary if e.diag and e.diag.message_primary else str(e)
        print(f"\n{RED}{BOLD}{msg}{RESET}")
    except ValueError:
        print(f"\n{RED}[ERRO] ID inválido.{RESET}")


def relatorio_ocupacao_mensal():
    titulo("RELATÓRIO DE OCUPAÇÃO MENSAL")
    try:
        ano = int(input(f"{BOLD}Ano (ex: 2025):{RESET} ").strip())
        mes = int(input(f"{BOLD}Mês (1-12):{RESET} ").strip())

        with conectar() as conn, conn.cursor() as cur:
            cur.execute(
                """
                SELECT sala_codigo, sala_tipo, total_reservas, total_horas_ocupadas, taxa_ocupacao_percentual
                FROM mv_ocupacao_mensal
                WHERE ano = %s AND mes = %s
                ORDER BY taxa_ocupacao_percentual DESC;
                """,
                (ano, mes),
            )
            linhas = cur.fetchall()

        print(f"\n{BOLD}Ocupação — {mes:02d}/{ano}:{RESET}")
        if not linhas:
            print(f"{YELLOW}Nenhum registro encontrado para este período.{RESET}")
            return

        print(f"{BOLD}{'Sala':<8} │ {'Tipo':<12} │ {'Reservas':>8} │ {'Horas':>7} │ {'Ocupação':>9}{RESET}")
        print("─" * 58)
        for cod, tipo, qtd, horas, taxa in linhas:
            print(f"{cod:<8} │ {tipo:<12} │ {qtd:>8} │ {horas:>6}h │ {taxa:>8}%")

    except ValueError:
        print(f"\n{RED}[ERRO] Ano e mês devem ser números.{RESET}")


def atualizar_mv():
    try:
        with conectar() as conn, conn.cursor() as cur:
            cur.execute("SELECT atualizar_relatorio_ocupacao();")
        print(f"\n{GREEN}{BOLD}[SUCESSO] Materialized View atualizada!{RESET}")
    except psycopg.Error as e:
        print(f"\n{RED}[ERRO] {e}{RESET}")


def menu():
    opcoes = {
        "1": listar_agenda_dia,
        "2": criar_reserva,
        "3": cancelar_reserva,
        "4": relatorio_ocupacao_mensal,
        "5": atualizar_mv,
    }

    while True:
        titulo("SISTEMA DE RESERVA DE SALAS — CI/UFPB")
        print(f"  {CYAN}[1]{RESET} Listar agenda de uma sala no dia")
        print(f"  {CYAN}[2]{RESET} Criar nova reserva")
        print(f"  {CYAN}[3]{RESET} Cancelar reserva")
        print(f"  {CYAN}[4]{RESET} Relatório de ocupação mensal")
        print(f"  {CYAN}[5]{RESET} Atualizar relatório mensal (Refresh MV)")
        print(f"  {DIM}[0] Sair{RESET}")
        escolha = input(f"\n{BOLD}Opção:{RESET} ").strip()

        if escolha == "0":
            print("Encerrando...")
            break
        acao = opcoes.get(escolha)
        if acao:
            acao()
            input(f"\n{DIM}Pressione ENTER para voltar ao menu...{RESET}")
            limpar_tela()
        else:
            print(f"{RED}Opção inválida.{RESET}")


if __name__ == "__main__":
    limpar_tela()
    menu()