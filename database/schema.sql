-- =============================================
-- Projeto: Sistema de Venda de Passagens Aereas
-- Descricao: Banco de dados para gerenciamento
-- de voos, passageiros, reservas e pagamentos.
-- Autor: [Seu nome completo]
-- Data: Dezembro de 2026
-- =============================================

-- 1. CRIACAO DO BANCO DE DADOS

CREATE DATABASE IF NOT EXISTS sistema_passagens_aereas
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE sistema_passagens_aereas;

-- 2. CRIACAO DAS TABELAS (DDL)

-- Tabela 01: Usuarios
-- Armazena as contas dos clientes do sistema.
-- Em producao, utilizar hashing de senhas com
-- Argon2id ou bcrypt, com salt individual.
-- Nunca armazenar senhas em texto puro.

CREATE TABLE IF NOT EXISTS usuarios (
    id_usuario INT AUTO_INCREMENT,
    nome VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL,
    senha_hash VARCHAR(255) NOT NULL,
    telefone VARCHAR(20),
    data_cadastro DATETIME NOT NULL
        DEFAULT CURRENT_TIMESTAMP,

    PRIMARY KEY (id_usuario),
    UNIQUE (email)
);

-- Tabela 02: Passageiros
-- Armazena os dados das pessoas que viajarao.

CREATE TABLE IF NOT EXISTS passageiros (
    id_passageiro INT AUTO_INCREMENT,
    nome VARCHAR(100) NOT NULL,
    cpf CHAR(11) NOT NULL,
    data_nascimento DATE NOT NULL,
    nacionalidade VARCHAR(50) NOT NULL,

    PRIMARY KEY (id_passageiro),
    UNIQUE (cpf)
);

-- Tabela 03: Companhias Aereas
-- Armazena as empresas responsaveis pelos voos.

CREATE TABLE IF NOT EXISTS companhias_aereas (
    id_companhia INT AUTO_INCREMENT,
    nome VARCHAR(100) NOT NULL,
    codigo_iata CHAR(2) NOT NULL,
    pais VARCHAR(50) NOT NULL,

    PRIMARY KEY (id_companhia),
    UNIQUE (codigo_iata)
);

-- Tabela 04: Aeroportos
-- Armazena os aeroportos de origem e destino.

CREATE TABLE IF NOT EXISTS aeroportos (
    id_aeroporto INT AUTO_INCREMENT,
    nome VARCHAR(150) NOT NULL,
    codigo_iata CHAR(3) NOT NULL,
    cidade VARCHAR(100) NOT NULL,
    estado VARCHAR(50),
    pais VARCHAR(50) NOT NULL,

    PRIMARY KEY (id_aeroporto),
    UNIQUE (codigo_iata)
);

-- Tabela 05: Voos
-- Gerencia horarios, rotas, capacidade e precos.
-- Os horarios dos voos serao armazenados em UTC.

CREATE TABLE IF NOT EXISTS voos (
    id_voo INT AUTO_INCREMENT,
    id_companhia INT NOT NULL,
    id_origem INT NOT NULL,
    id_destino INT NOT NULL,
    numero_voo VARCHAR(10) NOT NULL,
    data_partida DATETIME NOT NULL,
    data_chegada DATETIME NOT NULL,
    capacidade INT NOT NULL,
    preco_base DECIMAL(10,2) NOT NULL,
    status VARCHAR(20) NOT NULL
        DEFAULT 'programado',

    PRIMARY KEY (id_voo),

    CONSTRAINT fk_voos_companhia
        FOREIGN KEY (id_companhia)
        REFERENCES companhias_aereas(id_companhia)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    CONSTRAINT fk_voos_origem
        FOREIGN KEY (id_origem)
        REFERENCES aeroportos(id_aeroporto),

    CONSTRAINT fk_voos_destino
        FOREIGN KEY (id_destino)
        REFERENCES aeroportos(id_aeroporto),

    CONSTRAINT chk_voos_capacidade
        CHECK (capacidade > 0),

    CONSTRAINT chk_voos_preco
        CHECK (preco_base > 0),

    CONSTRAINT chk_voos_rota
        CHECK (id_origem <> id_destino),

    CONSTRAINT chk_voos_horarios
        CHECK (data_chegada > data_partida),

    CONSTRAINT chk_voos_status
        CHECK (status IN (
            'programado',
            'embarcando',
            'em_andamento',
            'concluido',
            'cancelado'
        )),

    UNIQUE (id_companhia, numero_voo, data_partida),

    INDEX idx_voos_rota (
        id_origem, id_destino, data_partida
    ),

    INDEX idx_voos_partida (data_partida)
);

-- Tabela 06: Reservas
-- Registra os pedidos realizados pelos usuarios.
-- O valor total sera calculado pelas passagens,
-- evitando o armazenamento de dados redundantes.

CREATE TABLE IF NOT EXISTS reservas (
    id_reserva INT AUTO_INCREMENT,
    id_usuario INT NOT NULL,
    codigo_reserva VARCHAR(10) NOT NULL,
    data_reserva DATETIME NOT NULL
        DEFAULT CURRENT_TIMESTAMP,
    status VARCHAR(20) NOT NULL
        DEFAULT 'pendente',

    PRIMARY KEY (id_reserva),
    UNIQUE (codigo_reserva),

    CONSTRAINT fk_reserva_usuario
        FOREIGN KEY (id_usuario)
        REFERENCES usuarios(id_usuario)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    CONSTRAINT chk_reservas_status
        CHECK (status IN (
            'pendente',
            'confirmada',
            'cancelada'
        )),

    INDEX idx_reservas_data (data_reserva)
);

-- Tabela 07: Passagens
-- Associa passageiros, reservas e voos.
-- Impede a duplicidade de assentos em um voo.

CREATE TABLE IF NOT EXISTS passagens (
    id_passagem INT AUTO_INCREMENT,
    id_reserva INT NOT NULL,
    id_passageiro INT NOT NULL,
    id_voo INT NOT NULL,
    assento VARCHAR(5) NOT NULL,
    classe VARCHAR(20) NOT NULL
        DEFAULT 'economica',
    valor DECIMAL(10,2) NOT NULL,

    PRIMARY KEY (id_passagem),

    CONSTRAINT fk_passagens_reserva
        FOREIGN KEY (id_reserva)
        REFERENCES reservas(id_reserva)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    CONSTRAINT fk_passagens_passageiro
        FOREIGN KEY (id_passageiro)
        REFERENCES passageiros(id_passageiro)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    CONSTRAINT fk_passagens_voo
        FOREIGN KEY (id_voo)
        REFERENCES voos(id_voo)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    CONSTRAINT chk_passagens_valor
        CHECK (valor > 0),

    CONSTRAINT chk_passagens_classe
        CHECK (classe IN (
            'economica',
            'executiva',
            'primeira_classe'
        )),

    CONSTRAINT uq_passagens_assento
        UNIQUE (id_voo, assento),

    CONSTRAINT uq_passagens_passageiro_voo
        UNIQUE (id_voo, id_passageiro)
);

-- Tabela 08: Pagamentos
-- Registra os pagamentos das reservas.
-- Cada reserva pode possuir apenas um
-- registro de pagamento.

CREATE TABLE IF NOT EXISTS pagamentos (
    id_pagamento INT AUTO_INCREMENT,
    id_reserva INT NOT NULL,
    valor DECIMAL(10,2) NOT NULL,
    metodo_pagamento VARCHAR(30) NOT NULL,
    data_pagamento DATETIME,
    status VARCHAR(20) NOT NULL
        DEFAULT 'pendente',

    PRIMARY KEY (id_pagamento),
    UNIQUE (id_reserva),

    CONSTRAINT fk_pagamentos_reserva
        FOREIGN KEY (id_reserva)
        REFERENCES reservas(id_reserva)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    CONSTRAINT chk_pagamentos_valor
        CHECK (valor > 0),

    CONSTRAINT chk_pagamentos_metodo
        CHECK (metodo_pagamento IN (
            'pix',
            'cartao_credito',
            'cartao_debito',
            'boleto'
        )),

    CONSTRAINT chk_pagamentos_status
        CHECK (status IN (
            'pendente',
            'aprovado',
            'recusado',
            'estornado'
        ))
);

-- FIM DA IMPLEMENTACAO DDL

-- =============================================
-- 3. INSERCAO DE DADOS (DML)
-- =============================================

USE sistema_passagens_aereas;

START TRANSACTION;

-- Tabela 01: Usuarios
-- Dados ficticios destinados aos testes.
-- Os hashes abaixo sao demonstrativos e nao
-- representam credenciais reais de autenticacao.

INSERT INTO usuarios
    (id_usuario, nome, email, senha_hash, data_cadastro)
VALUES
    (1, 'Carlos Almeida',
     'carlos@example.com',
     SHA2(RANDOM_BYTES(32), 256), '2026-11-01 10:00:00'),

    (2, 'Mariana Costa',
     'mariana@example.com',
     SHA2(RANDOM_BYTES(32), 256), '2026-11-05 14:30:00'),

    (3, 'Pedro Martins',
     'pedro@example.com',
     SHA2(RANDOM_BYTES(32), 256), '2026-11-10 09:15:00'),

    (4, 'Juliana Ribeiro',
     'juliana@example.com',
     SHA2(RANDOM_BYTES(32), 256), '2026-11-15 16:45:00'),

    (5, 'Rafael Santos',
     'rafael@example.com',
     SHA2(RANDOM_BYTES(32), 256), '2026-11-20 11:20:00');

     -- Tabela 02: Passageiros
-- Os CPFs sao propositalmente ficticios.

INSERT INTO passageiros
    (id_passageiro, nome, cpf,
     data_nascimento, nacionalidade)
VALUES
    (1, 'Carlos Almeida', '00000000001',
     '1985-05-12', 'Brasileira'),

    (2, 'Helena Almeida', '00000000002',
     '1988-08-23', 'Brasileira'),

    (3, 'Mariana Costa', '00000000003',
     '1996-03-15', 'Brasileira'),

    (4, 'Pedro Martins', '00000000004',
     '1992-07-10', 'Brasileira'),

    (5, 'Beatriz Martins', '00000000005',
     '1995-12-04', 'Brasileira'),

    (6, 'Juliana Ribeiro', '00000000006',
     '1998-02-18', 'Brasileira'),

    (7, 'Rafael Santos', '00000000007',
     '1990-09-25', 'Brasileira'),

    (8, 'Lucas Oliveira', '00000000008',
     '1997-06-30', 'Brasileira');

     -- Tabela 03: Companhias Aereas

INSERT INTO companhias_aereas
    (id_companhia, nome, codigo_iata, pais)
VALUES
    (1, 'GOL Linhas Aereas', 'G3', 'Brasil'),
    (2, 'LATAM Airlines', 'LA', 'Chile'),
    (3, 'Azul Linhas Aereas', 'AD', 'Brasil'),
    (4, 'TAP Air Portugal', 'TP', 'Portugal'),
    (5, 'Aerolineas Argentinas', 'AR', 'Argentina');

    -- Tabela 04: Aeroportos

INSERT INTO aeroportos
    (id_aeroporto, nome, codigo_iata,
     cidade, estado, pais)
VALUES
    (1, 'Aeroporto Internacional do Galeao',
     'GIG', 'Rio de Janeiro', 'RJ', 'Brasil'),

    (2, 'Aeroporto Internacional de Guarulhos',
     'GRU', 'Guarulhos', 'SP', 'Brasil'),

    (3, 'Aeroporto Santos Dumont',
     'SDU', 'Rio de Janeiro', 'RJ', 'Brasil'),

    (4, 'Aeroporto Internacional de Brasilia',
     'BSB', 'Brasilia', 'DF', 'Brasil'),

    (5, 'Aeroporto Internacional de Confins',
     'CNF', 'Confins', 'MG', 'Brasil'),

    (6, 'Aeroporto Internacional do Recife',
     'REC', 'Recife', 'PE', 'Brasil'),

    (7, 'Aeroporto Humberto Delgado',
     'LIS', 'Lisboa', NULL, 'Portugal'),

    (8, 'Aeroporto Internacional de Ezeiza',
     'EZE', 'Ezeiza', 'Buenos Aires', 'Argentina');

     -- Tabela 05: Voos
-- Horarios demonstrativos armazenados em UTC.

INSERT INTO voos
    (id_voo, id_companhia, id_origem,
     id_destino, numero_voo, data_partida,
     data_chegada, capacidade, preco_base, status)
VALUES
    (1, 1, 1, 2, 'G31001',
     '2027-01-10 10:00:00', '2027-01-10 11:15:00',
     180, 450.00, 'programado'),

    (2, 2, 3, 4, 'LA2001',
     '2027-01-12 12:00:00', '2027-01-12 13:45:00',
     174, 320.00, 'programado'),

    (3, 3, 2, 6, 'AD3001',
     '2027-01-15 14:00:00', '2027-01-15 17:00:00',
     136, 750.00, 'programado'),

    (4, 3, 4, 5, 'AD3002',
     '2027-01-16 09:00:00', '2027-01-16 10:30:00',
     118, 520.00, 'programado'),

    (5, 1, 6, 1, 'G31002',
     '2027-01-18 15:00:00', '2027-01-18 18:00:00',
     180, 680.00, 'programado'),

    (6, 2, 5, 2, 'LA2002',
     '2027-01-20 11:00:00', '2027-01-20 12:20:00',
     174, 380.00, 'cancelado'),

    (7, 4, 1, 7, 'TP4001',
     '2027-01-22 22:00:00', '2027-01-23 07:00:00',
     298, 2800.00, 'programado'),

    (8, 5, 2, 8, 'AR5001',
     '2027-01-25 12:00:00', '2027-01-25 15:00:00',
     170, 1250.00, 'programado'),

    (9, 2, 2, 4, 'LA2003',
     '2027-01-28 16:00:00', '2027-01-28 17:45:00',
     174, 580.00, 'programado'),

    (10, 1, 3, 5, 'G31003',
     '2027-01-30 13:00:00', '2027-01-30 14:10:00',
     180, 290.00, 'programado');

     -- Tabela 06: Reservas

INSERT INTO reservas
    (id_reserva, id_usuario, codigo_reserva,
     data_reserva, status)
VALUES
    (1, 1, 'RES001', '2026-12-01 10:00:00',
     'confirmada'),

    (2, 2, 'RES002', '2026-12-02 11:30:00',
     'confirmada'),

    (3, 3, 'RES003', '2026-12-02 14:00:00',
     'confirmada'),

    (4, 4, 'RES004', '2026-12-03 09:00:00',
     'pendente'),

    (5, 5, 'RES005', '2026-12-03 15:30:00',
     'confirmada'),

    (6, 1, 'RES006', '2026-12-04 10:20:00',
     'cancelada'),

    (7, 2, 'RES007', '2026-12-05 13:15:00',
     'confirmada'),

    (8, 3, 'RES008', '2026-12-06 16:00:00',
     'confirmada');

     -- Tabela 07: Passagens

INSERT INTO passagens
    (id_passagem, id_reserva, id_passageiro,
     id_voo, assento, classe, valor)
VALUES
    (1, 1, 1, 1, '12A', 'economica', 450.00),
    (2, 1, 2, 1, '12B', 'economica', 450.00),

    (3, 2, 3, 2, '08C', 'economica', 320.00),

    (4, 3, 4, 3, '03A', 'executiva', 1100.00),
    (5, 3, 5, 3, '03B', 'executiva', 1100.00),

    (6, 4, 6, 4, '15D', 'economica', 520.00),

    (7, 5, 7, 5, '10A', 'economica', 680.00),

    (8, 6, 1, 6, '22A', 'economica', 380.00),
    (9, 6, 2, 6, '22B', 'economica', 380.00),

    (10, 7, 3, 7, '05A', 'executiva', 3200.00),
    (11, 7, 8, 7, '05B', 'executiva', 3200.00),

    (12, 8, 4, 8, '14C', 'economica', 1250.00);

    -- Tabela 08: Pagamentos
-- Os valores correspondem ao total das passagens
-- associadas a cada reserva.

INSERT INTO pagamentos
    (id_pagamento, id_reserva, valor,
     metodo_pagamento, data_pagamento, status)
VALUES
    (1, 1, 900.00, 'pix',
     '2026-12-01 10:05:00', 'aprovado'),

    (2, 2, 320.00, 'cartao_credito',
     '2026-12-02 11:35:00', 'aprovado'),

    (3, 3, 2200.00, 'cartao_credito',
     '2026-12-02 14:10:00', 'aprovado'),

    (4, 4, 520.00, 'boleto',
     NULL, 'pendente'),

    (5, 5, 680.00, 'pix',
     '2026-12-03 15:35:00', 'aprovado'),

    (6, 6, 760.00, 'cartao_credito',
     '2026-12-04 10:25:00', 'estornado'),

    (7, 7, 6400.00, 'cartao_credito',
     '2026-12-05 13:20:00', 'aprovado'),

    (8, 8, 1250.00, 'cartao_debito',
     '2026-12-06 16:05:00', 'aprovado');

COMMIT;

-- FIM DA IMPLEMENTACAO DML

-- =============================================
-- 4. CONSULTAS SQL (SELECT)
-- =============================================

USE sistema_passagens_aereas;

-- Consulta 01: Pesquisa de voos por origem e destino.
-- Retorna os voos programados para a rota desejada.

SELECT
    v.numero_voo,
    c.nome AS companhia,
    a1.codigo_iata AS origem,
    a2.codigo_iata AS destino,
    v.data_partida,
    v.data_chegada,
    v.preco_base
FROM voos v
INNER JOIN companhias_aereas c
    ON v.id_companhia = c.id_companhia
INNER JOIN aeroportos a1
    ON v.id_origem = a1.id_aeroporto
INNER JOIN aeroportos a2
    ON v.id_destino = a2.id_aeroporto
WHERE a1.codigo_iata = 'GIG'
    AND a2.codigo_iata = 'GRU'
    AND v.status = 'programado'
ORDER BY v.preco_base ASC;

-- Consulta 02: Lista de passageiros de um voo.

SELECT
    v.numero_voo,
    p.nome AS passageiro,
    ps.assento,
    ps.classe,
    r.codigo_reserva
FROM passagens ps
INNER JOIN passageiros p
    ON ps.id_passageiro = p.id_passageiro
INNER JOIN voos v
    ON ps.id_voo = v.id_voo
INNER JOIN reservas r
    ON ps.id_reserva = r.id_reserva
WHERE v.numero_voo = 'G31001'
    AND v.id_voo = 1
    AND r.status = 'confirmada'
ORDER BY ps.assento ASC;

-- Consulta 03: Relatorio detalhado das reservas.

SELECT
    r.codigo_reserva,
    u.nome AS cliente,
    r.data_reserva,
    COUNT(ps.id_passagem) AS quantidade_passagens,
    COALESCE(SUM(ps.valor), 0) AS valor_total,
    r.status
FROM reservas r
INNER JOIN usuarios u
    ON r.id_usuario = u.id_usuario
LEFT JOIN passagens ps
    ON r.id_reserva = ps.id_reserva
GROUP BY
    r.id_reserva,
    r.codigo_reserva,
    u.nome,
    r.data_reserva,
    r.status
ORDER BY r.data_reserva DESC;

-- Consulta 04: Disponibilidade de assentos.
-- Reservas pendentes e confirmadas ocupam assentos.

SELECT
    v.numero_voo,
    v.capacidade,
    COUNT(r.id_reserva) AS assentos_ocupados,
    v.capacidade - COUNT(r.id_reserva)
        AS assentos_disponiveis,
    ROUND(
        COUNT(r.id_reserva) * 100.0 / v.capacidade,
        2
    ) AS percentual_ocupacao
FROM voos v
LEFT JOIN passagens ps
    ON v.id_voo = ps.id_voo
LEFT JOIN reservas r
    ON ps.id_reserva = r.id_reserva
    AND r.status IN ('confirmada', 'pendente')
WHERE v.status = 'programado'
GROUP BY
    v.id_voo,
    v.numero_voo,
    v.capacidade,
    v.data_partida
ORDER BY v.data_partida ASC;

-- Consulta 05: Faturamento por companhia aerea.

SELECT
    c.nome AS companhia,
    COUNT(ps.id_passagem) AS passagens_vendidas,
    ROUND(AVG(ps.valor), 2) AS valor_medio_passagem,
    SUM(ps.valor) AS faturamento_total
FROM companhias_aereas c
INNER JOIN voos v
    ON c.id_companhia = v.id_companhia
INNER JOIN passagens ps
    ON v.id_voo = ps.id_voo
INNER JOIN reservas r
    ON ps.id_reserva = r.id_reserva
INNER JOIN pagamentos pg
    ON r.id_reserva = pg.id_reserva
WHERE pg.status = 'aprovado'
    AND r.status = 'confirmada'
GROUP BY
    c.id_companhia,
    c.nome
ORDER BY faturamento_total DESC;

-- Consulta 06: Identificacao das rotas mais procuradas.

SELECT
    a1.codigo_iata AS origem,
    a2.codigo_iata AS destino,
    COUNT(ps.id_passagem) AS quantidade_passagens
FROM voos v
INNER JOIN aeroportos a1
    ON v.id_origem = a1.id_aeroporto
INNER JOIN aeroportos a2
    ON v.id_destino = a2.id_aeroporto
INNER JOIN passagens ps
    ON v.id_voo = ps.id_voo
INNER JOIN reservas r
    ON ps.id_reserva = r.id_reserva
WHERE r.status = 'confirmada'
    AND v.status <> 'cancelado'
GROUP BY
    a1.codigo_iata,
    a2.codigo_iata
HAVING COUNT(ps.id_passagem) >= 2
ORDER BY
    quantidade_passagens DESC,
    origem ASC,
    destino ASC;

    -- Consulta 07: Ranking de clientes por gastos.

SELECT
    u.nome AS cliente,
    COUNT(pg.id_pagamento) AS compras_aprovadas,
    COALESCE(SUM(pg.valor), 0) AS total_gasto
FROM usuarios u
LEFT JOIN reservas r
    ON u.id_usuario = r.id_usuario
    AND r.status = 'confirmada'
LEFT JOIN pagamentos pg
    ON r.id_reserva = pg.id_reserva
    AND pg.status = 'aprovado'
GROUP BY
    u.id_usuario,
    u.nome
ORDER BY total_gasto DESC;

-- Consulta 08: Relatorio financeiro de pagamentos.

SELECT
    metodo_pagamento,
    status,
    COUNT(id_pagamento) AS quantidade,
    SUM(valor) AS valor_total,
    ROUND(AVG(valor), 2) AS valor_medio
FROM pagamentos
GROUP BY
    metodo_pagamento,
    status
ORDER BY valor_total DESC;

-- FIM DAS CONSULTAS SQL

-- =============================================
-- 5. CRIACAO DE VIEW
-- =============================================

USE sistema_passagens_aereas;

-- View que apresenta os bilhetes aereos
-- das reservas confirmadas e pagas.

CREATE OR REPLACE VIEW vw_bilhetes_aereos AS
SELECT
    r.codigo_reserva,
    p.nome AS passageiro,
    c.nome AS companhia,
    v.numero_voo,
    a1.codigo_iata AS origem,
    a2.codigo_iata AS destino,
    v.data_partida,
    ps.assento,
    ps.classe,
    ps.valor
FROM passagens ps
JOIN passageiros p
    ON ps.id_passageiro = p.id_passageiro
JOIN reservas r
    ON ps.id_reserva = r.id_reserva
JOIN voos v
    ON ps.id_voo = v.id_voo
JOIN companhias_aereas c
    ON v.id_companhia = c.id_companhia
JOIN aeroportos a1
    ON v.id_origem = a1.id_aeroporto
JOIN aeroportos a2
    ON v.id_destino = a2.id_aeroporto
JOIN pagamentos pg
    ON r.id_reserva = pg.id_reserva
WHERE r.status = 'confirmada'
    AND pg.status = 'aprovado'
    AND v.status <> 'cancelado';

-- FIM DA CRIACAO DE VIEW