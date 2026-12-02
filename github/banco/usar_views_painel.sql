-- =====================================================================
--  RevGás – usar as views do painel
--  O SQL Editor mostra só o resultado da ÚLTIMA consulta:
--  selecione a linha que quer ver e aperte Ctrl+Enter.
-- =====================================================================

-- Quantos registros cada tabela tem (comece por aqui)
select tabela, registros,
       to_char(ultimo_registro at time zone 'America/Fortaleza', 'DD/MM/YYYY HH24:MI') as ultimo_registro
  from revgas.v_resumo_tabelas;

-- Tudo, de todas as tabelas
select * from revgas.v_todas_tabelas;

-- Uma tabela por vez
select * from revgas.v_todas_tabelas where tabela = 'clientes';
select * from revgas.v_todas_tabelas where tabela = 'pedidos';
select * from revgas.v_todas_tabelas where tabela = 'pedido_itens';
select * from revgas.v_todas_tabelas where tabela = 'enderecos';
select * from revgas.v_todas_tabelas where tabela = 'produtos';
select * from revgas.v_todas_tabelas where tabela = 'mensagens';
select * from revgas.v_todas_tabelas where tabela = 'chamados';
select * from revgas.v_todas_tabelas where tabela = 'eventos_seguranca';
select * from revgas.v_todas_tabelas where tabela = 'memoria_do_agente';

-- Só o que aconteceu hoje
select * from revgas.v_todas_tabelas
 where quando like to_char(now() at time zone 'America/Fortaleza', 'DD/MM/YYYY') || '%';

-- Tudo de um telefone (troque os 4 últimos dígitos)
select * from revgas.v_todas_tabelas where resumo like '%-2233%';
