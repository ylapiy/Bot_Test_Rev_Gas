-- =====================================================================
--  RevGás – consultas para conferir o que o bot gravou no banco
--  Supabase → SQL Editor. O editor mostra o resultado da ÚLTIMA consulta:
--  selecione só o bloco que quer ver e aperte Ctrl+Enter (ou "Run selected").
-- =====================================================================

-- 1) RESUMO GERAL (uma linha com os totais)
select
  (select count(*) from revgas.clientes)                                   as clientes,
  (select count(*) from revgas.clientes where pin_hash is not null)        as clientes_com_pin,
  (select count(*) from revgas.pedidos)                                    as pedidos,
  (select coalesce(sum(valor_total), 0) from revgas.pedidos
    where status <> 'cancelado')                                           as faturamento_rs,
  (select count(*) from revgas.pedidos where revgas_venda_id is not null)  as enviados_api_revgas,
  (select count(*) from revgas.mensagens)                                  as mensagens,
  (select count(*) from revgas.chamados where status = 'aberto')           as chamados_abertos,
  (select count(*) from revgas.eventos_seguranca)                          as eventos_seguranca,
  (select count(distinct session_id) from revgas_memoria.n8n_chat_histories) as conversas_na_memoria,
  (select max(criado_em) at time zone 'America/Fortaleza' from revgas.pedidos) as ultimo_pedido;

-- 2) PEDIDOS (mais recentes primeiro)
select p.id                                                  as pedido,
       to_char(p.criado_em at time zone 'America/Fortaleza', 'DD/MM HH24:MI') as quando,
       c.nome                                                as cliente,
       revgas.mascarar_telefone(c.telefone)                  as telefone,
       string_agg(i.quantidade || 'x ' || pr.nome, ', ')     as itens,
       p.valor_total,
       p.forma_pagamento                                     as pagamento,
       p.troco_para,
       e.rua || ', ' || e.numero || ' - ' || e.bairro || ', ' || e.cidade || '/' || e.uf as endereco,
       p.status                                              as status_bot,
       p.status_revgas,
       p.revgas_venda_id,
       p.erro_api
  from revgas.pedidos p
  join revgas.clientes c      on c.id = p.cliente_id
  join revgas.enderecos e     on e.id = p.endereco_id
  join revgas.pedido_itens i  on i.pedido_id = p.id
  join revgas.produtos pr     on pr.id = i.produto_id
 group by p.id, c.nome, c.telefone, e.rua, e.numero, e.bairro, e.cidade, e.uf
 order by p.criado_em desc
 limit 50;

-- 3) CLIENTES (telefone mascarado; o hash do PIN nunca aparece)
select c.id,
       c.nome,
       revgas.mascarar_telefone(c.telefone)                       as telefone,
       c.pin_hash is not null                                     as tem_pin,
       coalesce(c.verificado_ate > now(), false)                  as verificado_agora,
       coalesce(c.pin_bloqueado_ate > now(), false)               as bloqueado_agora,
       (select count(*) from revgas.pedidos p where p.cliente_id = c.id) as pedidos,
       to_char(c.criado_em at time zone 'America/Fortaleza', 'DD/MM HH24:MI') as cadastrado_em
  from revgas.clientes c
 order by c.criado_em desc;

-- 4) CONVERSAS (mensagens do cliente e do bot, com a intenção)
select to_char(m.criado_em at time zone 'America/Fortaleza', 'DD/MM HH24:MI:SS') as quando,
       revgas.mascarar_telefone(m.sessao)                         as telefone,
       m.direcao,
       m.intencao,
       left(m.texto, 200)                                         as texto
  from revgas.mensagens m
 order by m.criado_em desc
 limit 100;

-- 5) INTENÇÕES (o que os clientes mais pedem)
select * from revgas.v_intencoes;

-- 6) CHAMADOS PARA ATENDENTE
select ch.id,
       to_char(ch.criado_em at time zone 'America/Fortaleza', 'DD/MM HH24:MI') as quando,
       ch.motivo,
       ch.status,
       c.nome,
       revgas.mascarar_telefone(c.telefone) as telefone,
       left(ch.mensagem, 200)               as mensagem
  from revgas.chamados ch
  left join revgas.clientes c on c.id = ch.cliente_id
 order by ch.criado_em desc;

-- 7) EVENTOS DE SEGURANÇA (PIN criado, PIN errado, bloqueios)
select * from revgas.v_seguranca;

select to_char(ev.criado_em at time zone 'America/Fortaleza', 'DD/MM HH24:MI:SS') as quando,
       ev.tipo,
       revgas.mascarar_telefone(c.telefone) as telefone
  from revgas.eventos_seguranca ev
  left join revgas.clientes c on c.id = ev.cliente_id
 order by ev.criado_em desc
 limit 50;

-- 8) PRODUTOS E CACHE DE ESTOQUE DA API
select codigo, nome, preco, api_product_id, estoque, ativo,
       to_char(estoque_atualizado_em at time zone 'America/Fortaleza', 'DD/MM HH24:MI') as estoque_atualizado
  from revgas.produtos
 order by id;

-- 9) PEDIDOS POR DIA
select * from revgas.v_pedidos_por_dia;

-- 10) MEMÓRIA DO AGENTE (quantas mensagens cada conversa guarda)
select revgas.mascarar_telefone(session_id) as telefone,
       count(*)                             as mensagens_na_memoria,
       to_char(max(criado_em) at time zone 'America/Fortaleza', 'DD/MM HH24:MI') as ultima
  from revgas_memoria.n8n_chat_histories
 group by session_id
 order by max(criado_em) desc;

-- 11) CLIENTES CONFERIDOS NA API REVGÁS (GET /customers, a cada hora)
select id, revgas.mascarar_telefone(telefone) as telefone, nome, revgas_customer_id,
       coalesce(revgas_situacao, 'ainda não verificado') as situacao_api,
       to_char(revgas_ultima_compra at time zone 'America/Fortaleza', 'DD/MM/YYYY') as ultima_compra_revgas,
       to_char(revgas_verificado_em at time zone 'America/Fortaleza', 'DD/MM HH24:MI') as verificado_em
  from revgas.clientes
 order by id;

-- 12) FORMAS DE PAGAMENTO E BANDEIRAS (GET /payment-types e /card-brands, 1x por dia)
select 'forma' as tipo, payment_type as codigo, descricao, ativo,
       to_char(atualizado_em at time zone 'America/Fortaleza', 'DD/MM HH24:MI') as atualizado
  from revgas.formas_pagamento
union all
select 'bandeira', card_brand, descricao, ativo,
       to_char(atualizado_em at time zone 'America/Fortaleza', 'DD/MM HH24:MI')
  from revgas.bandeiras_cartao
 order by 1, 2;

-- 13) O QUE O BOT ESTÁ OFERECENDO AGORA (formas ativas ∩ formas que o bot sabe tratar)
select revgas.formas_pagamento_ativas();

-- 14) ENVIO DOS CLIENTES PARA A API (POST/PUT /customers, a cada 30 min)
select id, revgas.mascarar_telefone(telefone) as telefone, nome, revgas_customer_id,
       to_char(revgas_enviado_em at time zone 'America/Fortaleza', 'DD/MM HH24:MI') as enviado_em,
       revgas_envio_tentativas as tentativas, revgas_envio_erro as erro
  from revgas.clientes
 order by id;

-- 15) PEDIDOS QUE PRECISAM DE ATENÇÃO NO ENVIO (erro, aguardando ou presos em "enviando")
select id, status, revgas_venda_id, envio_tentativas, envio_reenviar as vai_tentar_de_novo, erro_api,
       to_char(criado_em at time zone 'America/Fortaleza', 'DD/MM HH24:MI') as criado
  from revgas.pedidos
 where revgas_venda_id is null
 order by criado_em desc;
