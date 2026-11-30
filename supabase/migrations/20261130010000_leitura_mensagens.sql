begin;

create function public.marcar_mensagens_visualizadas(
  p_usuario_id uuid, p_mensagem_ids bigint[]
)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_total integer;
begin
  if (select auth.uid()) is null or p_usuario_id is null
      or not vet_private.email_confirmado()
      or (p_usuario_id <> (select auth.uid()) and not vet_private.eh_veterinaria()) then
    raise exception 'Acesso não autorizado.' using errcode = '42501';
  end if;
  if p_mensagem_ids is null or cardinality(p_mensagem_ids) > 500 then
    raise exception 'Lista de mensagens inválida.' using errcode = '22023';
  end if;
  update public.mensagens set lida_em = now()
    where usuario_id = p_usuario_id and lida_em is null
      and id = any(p_mensagem_ids)
      and ((vet_private.eh_veterinaria() and autor_id = p_usuario_id)
        or (not vet_private.eh_veterinaria() and autor_id <> p_usuario_id));
  get diagnostics v_total = row_count;
  return v_total;
end;
$$;
revoke all on function public.marcar_mensagens_visualizadas(uuid, bigint[])
  from public, anon;
grant execute on function public.marcar_mensagens_visualizadas(uuid, bigint[])
  to authenticated;

commit;
