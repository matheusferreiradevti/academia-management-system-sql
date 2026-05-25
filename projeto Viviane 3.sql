-- ==========================================================
-- SISTEMA DE GESTAO ADMINISTRATIVA DE ACADEMIA
-- PROJETO - ENTREGA 3
-- Integrantes:
-- Guilherme Barbosa da Silva - RGM: 11252101450
-- Matheus da Silva Ferreira Souza - RGM: 11252101266
-- David Donizeti Martins - RGM: 11252202120
-- Numero do grupo: 5
-- Banco: MySQL
-- ==========================================================

DROP DATABASE IF EXISTS academia_db;
CREATE DATABASE academia_db;
USE academia_db;

-- ==========================================================
-- 1. SCRIPT DE CRIACAO DAS TABELAS CORRIGIDAS
-- Observacao: o campo ativo foi incluido para permitir exclusao logica.
-- CPF e telefone sao armazenados sem mascara, apenas numeros.
-- ==========================================================

CREATE TABLE aluno (
    id_aluno INT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(100) NOT NULL,
    cpf VARCHAR(11) NOT NULL UNIQUE,
    data_nascimento DATE NOT NULL,
    telefone VARCHAR(11),
    email VARCHAR(100),
    plano VARCHAR(80),
    status_acesso VARCHAR(20) DEFAULT 'LIBERADO',
    ativo BOOLEAN DEFAULT TRUE
);

CREATE TABLE plano (
    id_plano INT AUTO_INCREMENT PRIMARY KEY,
    nome_plano VARCHAR(80) NOT NULL,
    descricao VARCHAR(200),
    valor DECIMAL(10,2) NOT NULL,
    duracao_meses INT NOT NULL,
    ativo BOOLEAN DEFAULT TRUE
);

CREATE TABLE matricula (
    id_matricula INT AUTO_INCREMENT PRIMARY KEY,
    id_aluno INT NOT NULL,
    id_plano INT NOT NULL,
    data_inicio DATE NOT NULL,
    data_fim DATE NOT NULL,
    status_matricula VARCHAR(20) NOT NULL DEFAULT 'ATIVA',
    ativo BOOLEAN DEFAULT TRUE,
    CONSTRAINT fk_matricula_aluno FOREIGN KEY (id_aluno) REFERENCES aluno(id_aluno),
    CONSTRAINT fk_matricula_plano FOREIGN KEY (id_plano) REFERENCES plano(id_plano),
    CONSTRAINT chk_datas_matricula CHECK (data_fim > data_inicio)
);

CREATE TABLE pagamento (
    id_pagamento INT AUTO_INCREMENT PRIMARY KEY,
    id_matricula INT NOT NULL,
    data_pagamento DATE NOT NULL,
    valor_pago DECIMAL(10,2) NOT NULL,
    forma_pagamento VARCHAR(30) NOT NULL,
    status_pagamento VARCHAR(20) NOT NULL DEFAULT 'PAGO',
    ativo BOOLEAN DEFAULT TRUE,
    CONSTRAINT fk_pagamento_matricula FOREIGN KEY (id_matricula) REFERENCES matricula(id_matricula)
);

CREATE TABLE acesso (
    id_acesso INT AUTO_INCREMENT PRIMARY KEY,
    id_aluno INT NOT NULL,
    data_hora_acesso DATETIME NOT NULL,
    status_acesso VARCHAR(20) NOT NULL,
    ativo BOOLEAN DEFAULT TRUE,
    CONSTRAINT fk_acesso_aluno FOREIGN KEY (id_aluno) REFERENCES aluno(id_aluno)
);

CREATE TABLE instrutor (
    id_instrutor INT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(100) NOT NULL,
    cpf VARCHAR(11) NOT NULL UNIQUE,
    ativo BOOLEAN DEFAULT TRUE
);

CREATE TABLE treino (
    id_treino INT AUTO_INCREMENT PRIMARY KEY,
    objetivo VARCHAR(100) NOT NULL,
    nivel_dificuldade VARCHAR(30) NOT NULL,
    descricao_exercicios VARCHAR(255) NOT NULL,
    quantidade_series INT NOT NULL,
    repeticoes INT NOT NULL,
    tempo_descanso INT NOT NULL,
    duracao INT NOT NULL,
    ativo BOOLEAN DEFAULT TRUE
);

CREATE TABLE aluno_treino (
    id_aluno INT NOT NULL,
    id_treino INT NOT NULL,
    data DATE NOT NULL,
    ativo BOOLEAN DEFAULT TRUE,
    PRIMARY KEY (id_aluno, id_treino, data),
    CONSTRAINT fk_aluno_treino_aluno FOREIGN KEY (id_aluno) REFERENCES aluno(id_aluno),
    CONSTRAINT fk_aluno_treino_treino FOREIGN KEY (id_treino) REFERENCES treino(id_treino)
);

-- ==========================================================
-- 2. IMPLEMENTACAO DA REGRA DE NEGOCIO PRINCIPAL
-- RN01: um aluno pode possuir varias matriculas ao longo do tempo,
-- porem apenas uma matricula ativa simultaneamente.
-- Implementacao com triggers BEFORE INSERT e BEFORE UPDATE.
-- ==========================================================

DELIMITER $$

CREATE TRIGGER trg_matricula_bi_validar_ativa
BEFORE INSERT ON matricula
FOR EACH ROW
BEGIN
    IF NEW.status_matricula = 'ATIVA' AND EXISTS (
        SELECT 1
        FROM matricula
        WHERE id_aluno = NEW.id_aluno
          AND status_matricula = 'ATIVA'
          AND ativo = TRUE
          AND NEW.data_inicio <= data_fim
          AND NEW.data_fim >= data_inicio
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Regra de negocio: o aluno ja possui matricula ativa no periodo informado.';
    END IF;
END $$

CREATE TRIGGER trg_matricula_bu_validar_ativa
BEFORE UPDATE ON matricula
FOR EACH ROW
BEGIN
    IF NEW.status_matricula = 'ATIVA' AND NEW.ativo = TRUE AND EXISTS (
        SELECT 1
        FROM matricula
        WHERE id_aluno = NEW.id_aluno
          AND id_matricula <> OLD.id_matricula
          AND status_matricula = 'ATIVA'
          AND ativo = TRUE
          AND NEW.data_inicio <= data_fim
          AND NEW.data_fim >= data_inicio
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Regra de negocio: o aluno ja possui matricula ativa no periodo informado.';
    END IF;
END $$

DELIMITER ;

-- ==========================================================
-- 3. PROCEDURES DA TABELA ALUNO
-- ==========================================================

DELIMITER $$

CREATE PROCEDURE sp_inserir_aluno(
    IN p_nome VARCHAR(100),
    IN p_cpf VARCHAR(11),
    IN p_data_nascimento DATE,
    IN p_telefone VARCHAR(11),
    IN p_email VARCHAR(100),
    IN p_plano VARCHAR(80),
    IN p_status_acesso VARCHAR(20)
)
BEGIN
    INSERT INTO aluno (nome, cpf, data_nascimento, telefone, email, plano, status_acesso, ativo)
    VALUES (p_nome, p_cpf, p_data_nascimento, p_telefone, p_email, p_plano, p_status_acesso, TRUE);
END $$

CREATE PROCEDURE sp_atualizar_aluno(
    IN p_id_aluno INT,
    IN p_nome VARCHAR(100),
    IN p_telefone VARCHAR(11),
    IN p_email VARCHAR(100),
    IN p_plano VARCHAR(80),
    IN p_status_acesso VARCHAR(20)
)
BEGIN
    UPDATE aluno
    SET nome = p_nome,
        telefone = p_telefone,
        email = p_email,
        plano = p_plano,
        status_acesso = p_status_acesso
    WHERE id_aluno = p_id_aluno;
END $$

CREATE PROCEDURE sp_excluir_logico_aluno(IN p_id_aluno INT)
BEGIN
    UPDATE aluno
    SET ativo = FALSE,
        status_acesso = 'BLOQUEADO'
    WHERE id_aluno = p_id_aluno;
END $$

DELIMITER ;

-- ==========================================================
-- 4. PROCEDURES DA TABELA PLANO
-- ==========================================================

DELIMITER $$

CREATE PROCEDURE sp_inserir_plano(
    IN p_nome_plano VARCHAR(80),
    IN p_descricao VARCHAR(200),
    IN p_valor DECIMAL(10,2),
    IN p_duracao_meses INT
)
BEGIN
    INSERT INTO plano (nome_plano, descricao, valor, duracao_meses, ativo)
    VALUES (p_nome_plano, p_descricao, p_valor, p_duracao_meses, TRUE);
END $$

CREATE PROCEDURE sp_atualizar_plano(
    IN p_id_plano INT,
    IN p_nome_plano VARCHAR(80),
    IN p_descricao VARCHAR(200),
    IN p_valor DECIMAL(10,2),
    IN p_duracao_meses INT
)
BEGIN
    UPDATE plano
    SET nome_plano = p_nome_plano,
        descricao = p_descricao,
        valor = p_valor,
        duracao_meses = p_duracao_meses
    WHERE id_plano = p_id_plano;
END $$

CREATE PROCEDURE sp_excluir_logico_plano(IN p_id_plano INT)
BEGIN
    UPDATE plano
    SET ativo = FALSE
    WHERE id_plano = p_id_plano;
END $$

DELIMITER ;

-- ==========================================================
-- 5. PROCEDURES DA TABELA MATRICULA
-- ==========================================================

DELIMITER $$

CREATE PROCEDURE sp_inserir_matricula(
    IN p_id_aluno INT,
    IN p_id_plano INT,
    IN p_data_inicio DATE,
    IN p_data_fim DATE,
    IN p_status_matricula VARCHAR(20)
)
BEGIN
    START TRANSACTION;

    INSERT INTO matricula (id_aluno, id_plano, data_inicio, data_fim, status_matricula, ativo)
    VALUES (p_id_aluno, p_id_plano, p_data_inicio, p_data_fim, p_status_matricula, TRUE);

    COMMIT;
END $$

CREATE PROCEDURE sp_atualizar_matricula(
    IN p_id_matricula INT,
    IN p_id_plano INT,
    IN p_data_inicio DATE,
    IN p_data_fim DATE,
    IN p_status_matricula VARCHAR(20)
)
BEGIN
    UPDATE matricula
    SET id_plano = p_id_plano,
        data_inicio = p_data_inicio,
        data_fim = p_data_fim,
        status_matricula = p_status_matricula
    WHERE id_matricula = p_id_matricula;
END $$

CREATE PROCEDURE sp_excluir_logico_matricula(IN p_id_matricula INT)
BEGIN
    UPDATE matricula
    SET ativo = FALSE,
        status_matricula = 'INATIVA'
    WHERE id_matricula = p_id_matricula;
END $$

DELIMITER ;

-- ==========================================================
-- 6. PROCEDURES DA TABELA PAGAMENTO
-- ==========================================================

DELIMITER $$

CREATE PROCEDURE sp_inserir_pagamento(
    IN p_id_matricula INT,
    IN p_data_pagamento DATE,
    IN p_valor_pago DECIMAL(10,2),
    IN p_forma_pagamento VARCHAR(30),
    IN p_status_pagamento VARCHAR(20)
)
BEGIN
    INSERT INTO pagamento (id_matricula, data_pagamento, valor_pago, forma_pagamento, status_pagamento, ativo)
    VALUES (p_id_matricula, p_data_pagamento, p_valor_pago, p_forma_pagamento, p_status_pagamento, TRUE);
END $$

CREATE PROCEDURE sp_atualizar_pagamento(
    IN p_id_pagamento INT,
    IN p_data_pagamento DATE,
    IN p_valor_pago DECIMAL(10,2),
    IN p_forma_pagamento VARCHAR(30),
    IN p_status_pagamento VARCHAR(20)
)
BEGIN
    UPDATE pagamento
    SET data_pagamento = p_data_pagamento,
        valor_pago = p_valor_pago,
        forma_pagamento = p_forma_pagamento,
        status_pagamento = p_status_pagamento
    WHERE id_pagamento = p_id_pagamento;
END $$

CREATE PROCEDURE sp_excluir_logico_pagamento(IN p_id_pagamento INT)
BEGIN
    UPDATE pagamento
    SET ativo = FALSE,
        status_pagamento = 'CANCELADO'
    WHERE id_pagamento = p_id_pagamento;
END $$

DELIMITER ;

-- ==========================================================
-- 7. PROCEDURES DA TABELA ACESSO
-- ==========================================================

DELIMITER $$

CREATE PROCEDURE sp_inserir_acesso(
    IN p_id_aluno INT,
    IN p_data_hora_acesso DATETIME,
    IN p_status_acesso VARCHAR(20)
)
BEGIN
    INSERT INTO acesso (id_aluno, data_hora_acesso, status_acesso, ativo)
    VALUES (p_id_aluno, p_data_hora_acesso, p_status_acesso, TRUE);
END $$

CREATE PROCEDURE sp_atualizar_acesso(
    IN p_id_acesso INT,
    IN p_data_hora_acesso DATETIME,
    IN p_status_acesso VARCHAR(20)
)
BEGIN
    UPDATE acesso
    SET data_hora_acesso = p_data_hora_acesso,
        status_acesso = p_status_acesso
    WHERE id_acesso = p_id_acesso;
END $$

CREATE PROCEDURE sp_excluir_logico_acesso(IN p_id_acesso INT)
BEGIN
    UPDATE acesso
    SET ativo = FALSE,
        status_acesso = 'CANCELADO'
    WHERE id_acesso = p_id_acesso;
END $$

DELIMITER ;

-- ==========================================================
-- 8. PROCEDURES DA TABELA INSTRUTOR
-- ==========================================================

DELIMITER $$

CREATE PROCEDURE sp_inserir_instrutor(
    IN p_nome VARCHAR(100),
    IN p_cpf VARCHAR(11)
)
BEGIN
    INSERT INTO instrutor (nome, cpf, ativo)
    VALUES (p_nome, p_cpf, TRUE);
END $$

CREATE PROCEDURE sp_atualizar_instrutor(
    IN p_id_instrutor INT,
    IN p_nome VARCHAR(100),
    IN p_cpf VARCHAR(11)
)
BEGIN
    UPDATE instrutor
    SET nome = p_nome,
        cpf = p_cpf
    WHERE id_instrutor = p_id_instrutor;
END $$

CREATE PROCEDURE sp_excluir_logico_instrutor(IN p_id_instrutor INT)
BEGIN
    UPDATE instrutor
    SET ativo = FALSE
    WHERE id_instrutor = p_id_instrutor;
END $$

DELIMITER ;

-- ==========================================================
-- 9. PROCEDURES DA TABELA TREINO
-- ==========================================================

DELIMITER $$

CREATE PROCEDURE sp_inserir_treino(
    IN p_objetivo VARCHAR(100),
    IN p_nivel_dificuldade VARCHAR(30),
    IN p_descricao_exercicios VARCHAR(255),
    IN p_quantidade_series INT,
    IN p_repeticoes INT,
    IN p_tempo_descanso INT,
    IN p_duracao INT
)
BEGIN
    INSERT INTO treino (objetivo, nivel_dificuldade, descricao_exercicios, quantidade_series, repeticoes, tempo_descanso, duracao, ativo)
    VALUES (p_objetivo, p_nivel_dificuldade, p_descricao_exercicios, p_quantidade_series, p_repeticoes, p_tempo_descanso, p_duracao, TRUE);
END $$

CREATE PROCEDURE sp_atualizar_treino(
    IN p_id_treino INT,
    IN p_objetivo VARCHAR(100),
    IN p_nivel_dificuldade VARCHAR(30),
    IN p_descricao_exercicios VARCHAR(255),
    IN p_quantidade_series INT,
    IN p_repeticoes INT,
    IN p_tempo_descanso INT,
    IN p_duracao INT
)
BEGIN
    UPDATE treino
    SET objetivo = p_objetivo,
        nivel_dificuldade = p_nivel_dificuldade,
        descricao_exercicios = p_descricao_exercicios,
        quantidade_series = p_quantidade_series,
        repeticoes = p_repeticoes,
        tempo_descanso = p_tempo_descanso,
        duracao = p_duracao
    WHERE id_treino = p_id_treino;
END $$

CREATE PROCEDURE sp_excluir_logico_treino(IN p_id_treino INT)
BEGIN
    UPDATE treino
    SET ativo = FALSE
    WHERE id_treino = p_id_treino;
END $$

DELIMITER ;

-- ==========================================================
-- 10. PROCEDURES DA TABELA ALUNO_TREINO
-- ==========================================================

DELIMITER $$

CREATE PROCEDURE sp_inserir_aluno_treino(
    IN p_id_aluno INT,
    IN p_id_treino INT,
    IN p_data DATE
)
BEGIN
    INSERT INTO aluno_treino (id_aluno, id_treino, data, ativo)
    VALUES (p_id_aluno, p_id_treino, p_data, TRUE);
END $$

CREATE PROCEDURE sp_atualizar_aluno_treino(
    IN p_id_aluno INT,
    IN p_id_treino INT,
    IN p_data_antiga DATE,
    IN p_data_nova DATE
)
BEGIN
    UPDATE aluno_treino
    SET data = p_data_nova
    WHERE id_aluno = p_id_aluno
      AND id_treino = p_id_treino
      AND data = p_data_antiga;
END $$

CREATE PROCEDURE sp_excluir_logico_aluno_treino(
    IN p_id_aluno INT,
    IN p_id_treino INT,
    IN p_data DATE
)
BEGIN
    UPDATE aluno_treino
    SET ativo = FALSE
    WHERE id_aluno = p_id_aluno
      AND id_treino = p_id_treino
      AND data = p_data;
END $$

DELIMITER ;

-- ==========================================================
-- 11. DADOS PARA TESTE DAS PROCEDURES
-- ==========================================================

CALL sp_inserir_aluno('Ana Souza', '11111111111', '2001-03-10', '11900000001', 'ana@email.com', 'Mensal Basico', 'LIBERADO');
CALL sp_inserir_aluno('Bruno Lima', '22222222222', '1998-07-22', '11900000002', 'bruno@email.com', 'Mensal Completo', 'LIBERADO');
CALL sp_inserir_aluno('Carla Mendes', '33333333333', '1995-12-05', '11900000003', 'carla@email.com', 'Trimestral', 'LIBERADO');

CALL sp_inserir_plano('Mensal Basico', 'Plano mensal basico', 120.00, 1);
CALL sp_inserir_plano('Mensal Completo', 'Plano mensal completo', 160.00, 1);
CALL sp_inserir_plano('Anual', 'Plano anual com desconto', 1100.00, 12);

CALL sp_inserir_instrutor('Marcos Oliveira', '66666666666');
CALL sp_inserir_instrutor('Patricia Ramos', '77777777777');

CALL sp_inserir_treino('Hipertrofia', 'Intermediario', 'Peito, ombro e triceps', 4, 12, 60, 60);
CALL sp_inserir_treino('Resistencia', 'Iniciante', 'Cardio e circuito funcional', 3, 15, 45, 45);

CALL sp_inserir_matricula(1, 1, '2026-04-01', '2026-05-01', 'ATIVA');
CALL sp_inserir_matricula(2, 2, '2026-04-02', '2026-05-02', 'ATIVA');
CALL sp_inserir_matricula(3, 3, '2026-02-01', '2027-02-01', 'ATIVA');

CALL sp_inserir_pagamento(1, '2026-04-01', 120.00, 'PIX', 'PAGO');
CALL sp_inserir_pagamento(2, '2026-04-02', 160.00, 'CARTAO', 'PAGO');
CALL sp_inserir_pagamento(3, '2026-02-01', 1100.00, 'CARTAO', 'PAGO');

CALL sp_inserir_acesso(1, '2026-04-10 08:00:00', 'PERMITIDO');
CALL sp_inserir_acesso(2, '2026-04-10 09:30:00', 'PERMITIDO');
CALL sp_inserir_acesso(3, '2026-04-10 10:15:00', 'PERMITIDO');

CALL sp_inserir_aluno_treino(1, 1, '2026-04-01');
CALL sp_inserir_aluno_treino(2, 2, '2026-04-02');
CALL sp_inserir_aluno_treino(3, 1, '2026-04-03');

-- ==========================================================
-- 12. CONSULTAS DE CONFERENCIA
-- ==========================================================

SELECT * FROM aluno;
SELECT * FROM plano;
SELECT * FROM matricula;
SELECT * FROM pagamento;
SELECT * FROM acesso;
SELECT * FROM instrutor;
SELECT * FROM treino;
SELECT * FROM aluno_treino;

-- Teste opcional da regra de negocio RN01:
-- A chamada abaixo deve gerar erro, pois o aluno 1 ja possui matricula ativa no mesmo periodo.
-- CALL sp_inserir_matricula(1, 2, '2026-04-15', '2026-05-15', 'ATIVA');
