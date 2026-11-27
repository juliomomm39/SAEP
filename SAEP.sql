CREATE TABLE colaboradores (
    id_colaborador SERIAL PRIMARY KEY,
    nome VARCHAR(80) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    senha VARCHAR(50) NOT NULL,
    status VARCHAR(15) NOT NULL DEFAULT 'Ativo',
    CHECK (status IN ('Ativo', 'Inativo', 'Desligado'))
);


CREATE TABLE categorias (
    id_categoria SERIAL PRIMARY KEY,
    nome_categoria VARCHAR(50) NOT NULL UNIQUE
);


CREATE TABLE projetos (
    id_projeto SERIAL PRIMARY KEY,
    nome_projeto VARCHAR(100) NOT NULL,
    descricao VARCHAR(200),
    data_inicio DATE NOT NULL,
    data_fim DATE NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'Em andamento',
    CHECK (data_fim >= data_inicio),
    CHECK (status IN ('Planejado', 'Em andamento', 'Finalizado'))
);


CREATE TABLE tarefas (
    id_tarefa SERIAL PRIMARY KEY,
    id_colaborador INT NOT NULL REFERENCES colaboradores(id_colaborador),
    id_categoria INT NOT NULL REFERENCES categorias(id_categoria),
    id_projeto INT NOT NULL REFERENCES projetos(id_projeto),
    titulo VARCHAR(100) NOT NULL,
    descricao VARCHAR(200),
    prazo_entrega DATE NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'Pendente',
    data_criacao TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CHECK (status IN ('Pendente', 'Em andamento', 'Concluida', 'Cancelada'))
);


CREATE TABLE historico_tarefas (
    id_historico SERIAL PRIMARY KEY,
    id_tarefa INT NOT NULL REFERENCES tarefas(id_tarefa),
    descricao VARCHAR(200) NOT NULL,
    data_registro TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);


INSERT INTO colaboradores (nome, email, senha, status) VALUES
('Joao Silva', 'joao@email.com', 'senha123', 'Ativo'),
('Maria Santos', 'maria@email.com', 'senha456', 'Ativo'),
('Pedro Costa', 'pedro@email.com', 'senha789', 'Ativo');


INSERT INTO categorias (nome_categoria) VALUES
('Desenvolvimento'),
('Organizacao'),
('Documentacao');


INSERT INTO projetos (nome_projeto, descricao, data_inicio, data_fim, status) VALUES
('Sistema de Cadastro', 'Criacao de um sistema de cadastro', '2026-11-20', '2026-12-15', 'Em andamento'),
('Site da Empresa', 'Criacao do site da empresa', '2026-11-22', '2026-12-20', 'Planejado'),
('Controle de Estoque', 'Organizacao do estoque', '2026-11-25', '2026-12-25', 'Planejado');


CREATE OR REPLACE FUNCTION fn_buscar_colaboradores(p_termo VARCHAR)
RETURNS TABLE (
    id_colaborador INT,
    nome VARCHAR(80),
    email VARCHAR(100),
    status VARCHAR(15)
)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT
        c.id_colaborador,
        c.nome,
        c.email,
        c.status
    FROM colaboradores c
    WHERE c.nome ILIKE '%' || p_termo || '%'
    OR c.email ILIKE '%' || p_termo || '%';
END;
$$;


CREATE OR REPLACE FUNCTION fn_validar_tarefa()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM colaboradores
        WHERE id_colaborador = NEW.id_colaborador
        AND status = 'Ativo'
    ) THEN
        RAISE EXCEPTION 'O colaborador precisa estar ativo';
    END IF;

    NEW.data_criacao = CURRENT_TIMESTAMP;

    RETURN NEW;
END;
$$;


CREATE TRIGGER trg_validar_tarefa
BEFORE INSERT ON tarefas
FOR EACH ROW
EXECUTE FUNCTION fn_validar_tarefa();


CREATE OR REPLACE FUNCTION fn_registrar_historico()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO historico_tarefas (id_tarefa, descricao)
    VALUES (NEW.id_tarefa, 'Tarefa cadastrada');

    RETURN NEW;
END;
$$;


CREATE TRIGGER trg_registrar_historico
AFTER INSERT ON tarefas
FOR EACH ROW
EXECUTE FUNCTION fn_registrar_historico();


INSERT INTO tarefas (
    id_colaborador,
    id_categoria,
    id_projeto,
    titulo,
    descricao,
    prazo_entrega,
    status
) VALUES
(1, 1, 1, 'Criar tela de cadastro', 'Fazer a tela inicial do sistema', '2026-11-30', 'Em andamento'),
(2, 2, 2, 'Organizar as paginas', 'Separar as partes do site', '2026-12-05', 'Pendente'),
(3, 3, 3, 'Fazer documentacao', 'Escrever as informacoes do projeto', '2026-12-10', 'Pendente');


CREATE VIEW vw_painel_principal AS
SELECT
    colaboradores.nome,
    tarefas.titulo,
    categorias.nome_categoria AS categoria,
    tarefas.prazo_entrega,
    tarefas.status
FROM tarefas
INNER JOIN colaboradores
ON tarefas.id_colaborador = colaboradores.id_colaborador
INNER JOIN categorias
ON tarefas.id_categoria = categorias.id_categoria;


CREATE VIEW vw_cronograma_prazos AS
SELECT
    tarefas.id_tarefa,
    tarefas.titulo,
    tarefas.prazo_entrega,
    tarefas.status,
    tarefas.prazo_entrega - CURRENT_DATE AS dias_restantes,
    colaboradores.nome
FROM tarefas
INNER JOIN colaboradores
ON tarefas.id_colaborador = colaboradores.id_colaborador
ORDER BY tarefas.prazo_entrega ASC;