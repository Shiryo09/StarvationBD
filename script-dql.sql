-- ============================================================================
-- SCRIPT DE CONSULTAS, INVESTIGAÇÃO E RELATÓRIOS GERENCIAIS (DQL)
-- Projeto: Starvation Streetwear - Catálogo & E-commerce
-- Inspiração: Dark RPG (Fear & Hunger) e Obras de Kentaro Miura (Berserk)
-- Arquivo: script-dql.sql
-- Local: modelagem/script-dql.sql
-- ============================================================================

USE StarvationDB;

-- ============================================================================
-- INVESTIGAÇÃO PARA SANEAMENTO (UPDATES)
-- ============================================================================

-- 1. Investigação na tabela Produto (3 registros):
-- Localizar peças com estoque crítico (<= 8) para reposição/atualização de drop
-- ou peças de prata 925 que sofreram reajuste de matéria-prima.
SELECT idProduto, nomeProduto, precoUnitario, estoque, edicaoDrop, descontoPercentual
FROM Produto
WHERE estoque <= 8 OR nomeProduto LIKE '%925%';

-- Resultado encontrado:
-- | idProduto | nomeProduto                                 | precoUnitario | estoque | edicaoDrop          | descontoPercentual |
-- | 2         | Camiseta Heavyweight The Eclipse / God Hand | 169.90        | 8       | Drop 01 - Despertar | 0.00               |
-- | 3         | Camiseta Boxy Gro-goroth: God of Destruction| 149.90        | 5       | Drop 01 - Despertar | 0.00               |
-- | 6         | Anel Maciço Behelit's Awakening 925         | 229.90        | 6       | Drop 01 - Despertar | 0.00               |


-- 2. Investigação na tabela Cliente (2 registros):
-- Localizar clientes que solicitaram atualização de telefone ou retificação de nome.
SELECT idCliente, nome, telefone
FROM Cliente
WHERE nome LIKE 'Rodrigo%' OR nome LIKE 'Casca%';

-- Resultado encontrado:
-- | idCliente | nome                   | telefone        |
-- | 1         | Rodrigo Alvares        | (11) 98765-1122 |
-- | 4         | Casca Ribeiro Mendonça | (21) 97321-9876 |


-- 3. Investigação na tabela Pedido (2 registros):
-- Localizar pedidos ainda marcados como 'Processando' até 2026-10-02 que já foram
-- despachados ou entregues e precisam receber código de rastreio e observação.
SELECT idPedido, idCliente, dataPedido, statusPedido, codigoRastreio, observacao
FROM Pedido
WHERE statusPedido = 'Processando' AND dataPedido <= '2026-10-02';

-- Resultado encontrado:
-- | idPedido | idCliente | dataPedido | statusPedido | codigoRastreio | observacao                  |
-- | 3        | 3         | 2026-10-02 | Processando  | NULL           | Pedido padrão de catálogo   |
-- | 4        | 4         | 2026-10-02 | Processando  | NULL           | Pedido padrão de catálogo   |


-- 4. Investigação na tabela EnderecoEntrega (1 registro):
-- Localizar o endereço do cliente Judeau para correção do número e complemento.
SELECT e.idEndereco, e.idCliente, e.logradouro, e.numero, e.complemento
FROM EnderecoEntrega e
INNER JOIN Cliente c ON e.idCliente = c.idCliente
WHERE c.nome LIKE 'Judeau%';

-- Resultado encontrado:
-- | idEndereco | idCliente | logradouro                   | numero | complemento |
-- | 5          | 5         | Rua do Acampamento Mercenário| 12     | Casa        |


-- ============================================================================
-- INVESTIGAÇÃO PARA EXPURGO (DELETES)
-- ============================================================================

-- 1. Investigação de Fornecedor sem vínculo com produtos (1º registro para expurgo):
-- A empresa de embalagens foi cadastrada por engano como fornecedora de peças de catálogo.
-- Verificando se há dependências na tabela filha Produto.
SELECT f.idFornecedor, f.razaoSocial, COUNT(p.idProduto) AS total_produtos_vinculados
FROM Fornecedor f
LEFT JOIN Produto p ON f.idFornecedor = p.idFornecedor
WHERE f.razaoSocial LIKE '%Embalagens%'
GROUP BY f.idFornecedor, f.razaoSocial;

-- Resultado encontrado:
-- | idFornecedor | razaoSocial                         | total_produtos_vinculados |
-- | 5            | Embalagens & Lacres Brutalistas SA  | 0                         |
-- Dependências: Nenhuma (0 produtos vinculados). Exclusão direta segura em Fornecedor.


-- 2. Investigação de Imagem secundária duplicada/desativada (2º registro para expurgo):
-- Verificando imagem secundária (ehPrincipal = 0) de costas para remoção da galeria.
SELECT idImagem, idProduto, caminhoImagem, tipoVisualizacao, ehPrincipal
FROM ProdutoImagem
WHERE tipoVisualizacao = 'Costas' AND ehPrincipal = 0;

-- Resultado encontrado:
-- | idImagem | idProduto | caminhoImagem                            | tipoVisualizacao | ehPrincipal |
-- | 2        | 1         | img/camisetas/camisa_mahabre_costas.jpg  | Costas           | 0           |
-- Dependências: ProdutoImagem é tabela folha (não possui tabelas filhas). Exclusão direta segura.


-- 3. Investigação de Pedido com pagamento via Boleto expirado/cancelado (3º registro para expurgo):
-- Verificando o pedido e suas dependências nas tabelas filhas Pagamento e ItemPedido.
SELECT p.idPedido, p.idCliente, p.dataPedido, p.statusPedido, pg.idPagamento, pg.formaPagamento
FROM Pedido p
INNER JOIN Pagamento pg ON p.idPedido = pg.idPedido
WHERE pg.formaPagamento = 'BOLETO';

-- Resultado encontrado:
-- | idPedido | idCliente | dataPedido | statusPedido | idPagamento | formaPagamento |
-- | 5        | 5         | 2026-10-03 | Processando  | 5           | BOLETO         |

-- Verificando os itens dependentes na tabela filha ItemPedido para o idPedido = 5:
SELECT idItemPedido, idPedido, idProduto, quantidade, subtotal
FROM ItemPedido
WHERE idPedido = 5;

-- Resultado encontrado:
-- | idItemPedido | idPedido | idProduto | quantidade | subtotal |
-- | 8            | 5        | 4         | 1          | 99.90    |
-- | 9            | 5        | 1         | 1          | 159.90   |
-- Ordem obrigatória de exclusão para preservar integridade referencial:
-- 1º: DELETE FROM Pagamento WHERE idPagamento = 5; (filha)
-- 2º: DELETE FROM ItemPedido WHERE idPedido = 5; (filha)
-- 3º: DELETE FROM Pedido WHERE idPedido = 5; (pai)


-- ============================================================================
-- RELATÓRIOS GERENCIAIS E ANÁLISES CRUZADAS (PÓS-SANEAMENTO)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 3.1. Relatório de Cruzamento Completo (INNER JOIN + ORDER BY com 2 critérios)
-- Pergunta de negócio: Quais foram todos os itens vendidos nos pedidos ativos
-- da Starvation após o saneamento, detalhando cliente, data, status, peça e valor,
-- ordenados dos pedidos mais recentes para os mais antigos e pelo maior subtotal?
-- ----------------------------------------------------------------------------
SELECT
    c.nome AS Cliente,
    p.idPedido AS Pedido,
    p.dataPedido AS DataPedido,
    p.statusPedido AS Status,
    prod.nomeProduto AS Produto,
    ip.quantidade AS Qtd,
    ip.subtotal AS Subtotal
FROM Pedido p
INNER JOIN Cliente c ON p.idCliente = c.idCliente
INNER JOIN ItemPedido ip ON p.idPedido = ip.idPedido
INNER JOIN Produto prod ON ip.idProduto = prod.idProduto
ORDER BY p.dataPedido DESC, ip.subtotal DESC;

-- Resultado encontrado:
-- | Cliente                      | Pedido | DataPedido | Status   | Produto                                     | Qtd | Subtotal |
-- | Lucas Guts Ferreira          | 3      | 2026-10-02 | Enviado  | Anel Maciço Behelit's Awakening 925         | 1   | 229.90   |
-- | Casca Ribeiro Mendonça Silva | 4      | 2026-10-02 | Entregue | Camiseta Boxy Gro-goroth: God of Destruction| 1   | 149.90   |
-- | Lucas Guts Ferreira          | 3      | 2026-10-02 | Enviado  | Amuleto Relíquia: God of Fear and Hunger    | 1   | 139.90   |
-- | Beatriz Falcone              | 2      | 2026-10-01 | Enviado  | Camiseta Heavyweight The Eclipse / God Hand | 2   | 339.80   |
-- | Rodrigo Alvares              | 1      | 2026-10-01 | Entregue | Camiseta Oversized Dungeons of Ma'habre     | 1   | 159.90   |
-- | Rodrigo Alvares              | 1      | 2026-10-01 | Entregue | Dad Hat Vintage Brand of Torment            | 1   | 99.90    |
-- | Beatriz Falcone              | 2      | 2026-10-01 | Enviado  | Gorro Beanie Ribbed Crow Mauler             | 1   | 89.90    |


-- ----------------------------------------------------------------------------
-- 3.2. Relatório de Ociosidade ou Pendências (LEFT JOIN + WHERE ... IS NULL)
-- Pergunta de negócio: Quais clientes cadastrados no e-commerce da Starvation
-- não possuem nenhum pedido ativo registrado no momento (incluindo sua cidade/UF),
-- para direcionamento de campanhas de reengajamento do próximo drop?
-- ----------------------------------------------------------------------------
SELECT
    c.idCliente AS ID,
    c.nome AS Cliente,
    e.cidade AS Cidade,
    e.uf AS UF,
    c.dataCadastro AS DataCadastro
FROM Cliente c
LEFT JOIN EnderecoEntrega e ON c.idCliente = e.idCliente
LEFT JOIN Pedido p ON c.idCliente = p.idCliente
WHERE p.idPedido IS NULL
ORDER BY c.nome ASC;

-- Resultado encontrado:
-- | ID | Cliente               | Cidade         | UF | DataCadastro        |
-- | 5  | Judeau Silveira Ramos | Belo Horizonte | MG | 2026-10-01 02:40:00 |


-- ----------------------------------------------------------------------------
-- 3.3. Relatório de Indicadores e Agrupamento (INNER JOIN + GROUP BY + Agregações)
-- Pergunta de negócio: Qual é o desempenho financeiro de cada categoria do catálogo
-- (quantidade de pedidos, volume total de peças vendidas, faturamento total e
-- ticket médio por item), ordenado da categoria mais rentável para a menos rentável?
-- ----------------------------------------------------------------------------
SELECT
    cat.nomeCategoria AS Categoria,
    COUNT(DISTINCT ip.idPedido) AS QtdPedidos,
    SUM(ip.quantidade) AS PecasVendidas,
    ROUND(SUM(ip.subtotal), 2) AS FaturamentoTotal,
    ROUND(AVG(ip.subtotal), 2) AS TicketMedioItem
FROM Categoria cat
INNER JOIN Produto prod ON cat.idCategoria = prod.idCategoria
INNER JOIN ItemPedido ip ON prod.idProduto = ip.idProduto
GROUP BY cat.idCategoria, cat.nomeCategoria
ORDER BY FaturamentoTotal DESC;

-- Resultado encontrado:
-- | Categoria              | QtdPedidos | PecasVendidas | FaturamentoTotal | TicketMedioItem |
-- | Camisetas Oversized    | 3          | 4             | 649.60           | 216.53          |
-- | Acessórios & Relíquias | 1          | 2             | 369.80           | 184.90          |
-- | Bonés & Headwear       | 2          | 2             | 189.80           | 94.90           |
