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