-- =====================================================================
--  RevGás – views para ver tudo de uma vez no SQL Editor
--  Rode este arquivo uma vez. Depois é só usar:
--     select * from revgas.v_resumo_tabelas;   -- quantos registros em cada tabela
--     select * from revgas.v_todas_tabelas;    -- o conteúdo de todas as tabelas juntas
--  Telefones aparecem mascarados e o hash do PIN nunca aparece.
-- =====================================================================

-- Quantos registros tem cada tabela e quando foi o último
create or replace view revgas.v_resumo_tabelas with (security_invoker = on) as
          select 1 as ordem, 'clientes' as tabela, count(*) as registros, max(criado_em) as ultimo_registro from revgas.clientes
union all select 2, 'enderecos',          count(*), max(criado_em) from revgas.enderecos
union all select 3, 'produtos',           count(*), max(atualizado_em) from revgas.produtos
union all select 4, 'pedidos',            count(*), max(criado_em) from revgas.pedidos
union all select 5, 'pedido_itens',       count(*), null::timestamptz from revgas.pedido_itens
union all select 6, 'mensagens',          count(*), max(criado_em) from revgas.mensagens
union all select 7, 'chamados',           count(*), max(criado_em) from revgas.chamados
union all select 8, 'eventos_seguranca',  count(*), max(criado_em) from revgas.eventos_seguranca
union all select 9, 'memoria_do_agente',  count(*), max(criado_em) from revgas_memoria.n8n_chat_histories
union all select 10, 'formas_pagamento',  count(*), max(atualizado_em) from revgas.formas_pagamento
union all select 11, 'bandeiras_cartao',  count(*), max(atualizado_em) from revgas.bandeiras_cartao
order by ordem;

-- Todas as tabelas numa lista só: tabela | id | quando | resumo
create or replace view revgas.v_todas_tabelas with (security_invoker = on) as
select tabela, id, to_char(quando at time zone 'America/Fortaleza', 'DD/MM/YYYY HH24:MI:SS') as quando, resumo
from (
  select 1 as ordem, 'clientes' as tabela, c.id, c.criado_em as quando,
         concat_ws(' | ', coalesce(c.nome, '(sem nome)'), revgas.mascarar_telefone(c.telefone),
                   case when c.pin_hash is not null then 'tem PIN' else 'sem PIN' end,
                   case when c.pin_bloqueado_ate > now() then 'BLOQUEADO' end,
                   case when c.verificado_ate > now() then 'verificado agora' end,
                   'API: ' || coalesce(c.revgas_situacao, 'não verificado'),
                   case when c.revgas_enviado_em is not null then 'enviado à API' end,
                   case when c.revgas_envio_erro is not null then 'ERRO ENVIO' end,
                   case when c.revgas_customer_id is not null then 'Customer ' || c.revgas_customer_id end) as resumo
    from revgas.clientes c
  union all
  select 2, 'enderecos', e.id, e.criado_em,
         concat_ws(' | ', 'cliente ' || e.cliente_id, e.bairro, e.cidade || '/' || e.uf,
                   case when e.principal then 'principal' end)
    from revgas.enderecos e
  union all
  select 3, 'produtos', p.id, p.atualizado_em,
         concat_ws(' | ', p.codigo, p.nome, 'R$ ' || p.preco, 'API id ' || p.api_product_id,
                   'estoque ' || coalesce(p.estoque::text, '?'), case when not p.ativo then 'inativo' end)
    from revgas.produtos p
  union all
  select 4, 'pedidos', p.id, p.criado_em,
         concat_ws(' | ', 'cliente ' || p.cliente_id, 'R$ ' || p.valor_total, p.forma_pagamento, p.bandeira_cartao,
                   case when p.troco_para is not null then 'troco p/ R$ ' || p.troco_para end,
                   'status ' || p.status, 'RevGás ' || coalesce(p.status_revgas, '-'),
                   case when p.revgas_venda_id is not null then 'venda ' || p.revgas_venda_id end,
                   case when p.erro_api is not null then 'ERRO API' end)
    from revgas.pedidos p
  union all
  select 5, 'pedido_itens', i.id, pe.criado_em,
         concat_ws(' | ', 'pedido ' || i.pedido_id, i.quantidade || 'x ' || pr.nome, 'R$ ' || i.preco_unitario || ' cada')
    from revgas.pedido_itens i
    join revgas.pedidos pe on pe.id = i.pedido_id
    join revgas.produtos pr on pr.id = i.produto_id
  union all
  select 6, 'mensagens', m.id, m.criado_em,
         concat_ws(' | ', revgas.mascarar_telefone(m.sessao), m.direcao, coalesce(m.intencao, '-'), left(m.texto, 150))
    from revgas.mensagens m
  union all
  select 7, 'chamados', ch.id, ch.criado_em,
         concat_ws(' | ', ch.motivo, ch.status, 'cliente ' || coalesce(ch.cliente_id::text, '?'), left(ch.mensagem, 150))
    from revgas.chamados ch
  union all
  select 8, 'eventos_seguranca', ev.id, ev.criado_em,
         concat_ws(' | ', ev.tipo, 'cliente ' || coalesce(ev.cliente_id::text, '?'))
    from revgas.eventos_seguranca ev
  union all
  select 9, 'memoria_do_agente', h.id, h.criado_em,
         concat_ws(' | ', revgas.mascarar_telefone(h.session_id), h.message->>'type',
                   left(coalesce(h.message->'data'->>'content', h.message::text), 150))
    from revgas_memoria.n8n_chat_histories h
  union all
  select 10, 'formas_pagamento', f.api_id, f.atualizado_em,
         concat_ws(' | ', f.payment_type, f.descricao, case when f.ativo then 'ativa' else 'inativa' end)
    from revgas.formas_pagamento f
  union all
  select 11, 'bandeiras_cartao', b.api_id, b.atualizado_em,
         concat_ws(' | ', b.card_brand, b.descricao, case when b.ativo then 'ativa' else 'inativa' end)
    from revgas.bandeiras_cartao b
) t
order by ordem, t.quando desc;

-- As views ficam só para o administrador (SQL Editor). O bot e a API pública não as acessam.
revoke all on revgas.v_resumo_tabelas, revgas.v_todas_tabelas from public, anon, authenticated;
