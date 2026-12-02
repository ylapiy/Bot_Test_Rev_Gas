-- =====================================================================
--  RevGás – TODAS as tabelas, com TODAS as colunas, numa consulta só
--  Rode este arquivo uma vez. Depois:
--     select * from revgas.v_tabelas_completas;
--  Cada linha = um registro de alguma tabela; a coluna "dados" traz todas as colunas dele.
--  Telefone mascarado e hash do PIN removido.
-- =====================================================================
create or replace view revgas.v_tabelas_completas with (security_invoker = on) as
select tabela, id, dados
from (
  select 1 as ordem, 'clientes' as tabela, c.id,
         (to_jsonb(c) - 'pin_hash' - 'telefone')
           || jsonb_build_object('telefone', revgas.mascarar_telefone(c.telefone),
                                 'tem_pin', c.pin_hash is not null) as dados
    from revgas.clientes c
  union all select 2, 'enderecos',         e.id,  to_jsonb(e)  from revgas.enderecos e
  union all select 3, 'produtos',          p.id,  to_jsonb(p)  from revgas.produtos p
  union all select 4, 'pedidos',           p.id,
         to_jsonb(p) - 'sessao' - 'chave_idempotencia' || jsonb_build_object('sessao', revgas.mascarar_telefone(p.sessao))
    from revgas.pedidos p
  union all select 5, 'pedido_itens',      i.id,  to_jsonb(i)  from revgas.pedido_itens i
  union all select 6, 'mensagens',         m.id,
         to_jsonb(m) - 'sessao' || jsonb_build_object('sessao', revgas.mascarar_telefone(m.sessao))
    from revgas.mensagens m
  union all select 7, 'chamados',          ch.id, to_jsonb(ch) from revgas.chamados ch
  union all select 8, 'eventos_seguranca', ev.id, to_jsonb(ev) from revgas.eventos_seguranca ev
  union all select 9, 'memoria_do_agente', h.id,
         to_jsonb(h) - 'session_id' || jsonb_build_object('session_id', revgas.mascarar_telefone(h.session_id))
    from revgas_memoria.n8n_chat_histories h
  union all select 10, 'formas_pagamento', f.api_id, to_jsonb(f) from revgas.formas_pagamento f
  union all select 11, 'bandeiras_cartao', b.api_id, to_jsonb(b) from revgas.bandeiras_cartao b
) t
order by ordem, id;

revoke all on revgas.v_tabelas_completas from public, anon, authenticated;

-- Para usar (selecione uma linha e aperte Ctrl+Enter):
-- select * from revgas.v_tabelas_completas;
-- select * from revgas.v_tabelas_completas where tabela = 'pedidos';
-- select tabela, count(*) from revgas.v_tabelas_completas group by tabela order by tabela;
