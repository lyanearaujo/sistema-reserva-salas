# Sistema de Reserva de SALAS [Projeto Banco de Dados I]

Sistema de gerenciamento de reservas de salas de aula, laboratórios e auditórios desenvolvido em **PostgreSQL**, com aplicação de linha de comando (CLI) em **Python (`psycopg`)** sem uso de ORM. Toda a integridade referencial, regras de negócio, controle de concorrência, auditoria e segurança são garantidos diretamente no banco de dados.

#### Alunas:
- Lyane Araújo Silva - 20240036749
- Maria Clara de Melo Queiroz - 20240036767

## Estrutura de Arquivos
```text
sistema-reserva-salas/
├── app/
│   └── main.py                     # Aplicação CLI (opera apenas via Views e Functions)
├── docs/
│   ├── diagrama-conceitual.png     # Modelo Entidade-Relacionamento (MER)
│   └── diagrama-logico.png         # Modelo Relacional Normalizado (3FN)
├── sql/
│   ├── 01_schema.sql               # Extensão btree_gist, tipos ENUM, DOMAIN e 6 tabelas
│   ├── 02_trig.sql                 # Triggers de regras de negócio e auditoria (JSONB)
│   ├── 03_func.sql                 # Functions SECURITY DEFINER (CRUD, cálculo e refresh)
│   ├── 04_views.sql                # Views comuns e Materialized View de ocupação
│   ├── 05_seed.sql                 # Carga de 50 usuários, 24 salas e 15.000 reservas
│   ├── 06_consult.sql              # 5 consultas analíticas (JOIN, Subquery, CTE, Window)
│   ├── 07_peformance.sql           # Criação de índices (B-Tree/GiST) e EXPLAIN ANALYZE
│   └── 08_safety.sql               # Role app_reservas e controle de privilégios
├── tests/
│   ├── app/                        # Evidências de execução e validações via menu CLI
│   ├── concorrencia/               # Evidências de lock simultâneo em 2 sessões (GiST)
│   ├── consulta/                   # Saídas das consultas analíticas
│   ├── performance/                # Comparativo EXPLAIN ANALYZE antes e depois dos índices
│   └── segurança/                  # Evidências de bloqueio de acesso direto às tabelas
└── README.md
```

## Modelagem
1. Diagrama Conceitual:
![diagrama-conceitual](/docs/diagrama-conceitual.png)

2. Diagrama Lógico:
![diagrama-logico](/docs/diagrama-logico.png)

## Criação do Banco de Dados
Crie o banco de dados `sistema-reservas` e execute os scripts na ordem numérica:
```bash
sudo -u postgres createdb sistema_reservas

sudo -u postgres psql -d sistema_reservas -f sql/01_schema.sql
sudo -u postgres psql -d sistema_reservas -f sql/02_trig.sql
sudo -u postgres psql -d sistema_reservas -f sql/03_func.sql
sudo -u postgres psql -d sistema_reservas -f sql/04_views.sql
sudo -u postgres psql -d sistema_reservas -f sql/05_seed.sql
sudo -u postgres psql -d sistema_reservas -f sql/06_consult.sql
sudo -u postgres psql -d sistema_reservas -f sql/07_peformance.sql
sudo -u postgres psql -d sistema_reservas -f sql/08_safety.sql
```

## Aplicação
1. Crie e ative o ambiente virtual Python e instale o driver psycopg:
```bash
python3 -m venv .venv
source .venv/bin/activate
pip install "psycopg[binary]"
```

2. Verifique as credenciais em app/main.py (conectando com a role restrita app_reservas) e inicie o sistema:
```bash
python3 app/main.py
```