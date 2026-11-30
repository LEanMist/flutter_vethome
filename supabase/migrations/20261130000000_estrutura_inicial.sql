begin;

create schema if not exists vet_private;
revoke all on schema vet_private from public, anon, authenticated;
grant usage on schema vet_private to authenticated;

create table public.usuarios (
  id uuid primary key references auth.users(id) on delete cascade,
  nome text not null check (length(trim(nome)) >= 2),
  data_nascimento date not null check (data_nascimento <= current_date),
  genero text not null check (genero in ('feminino', 'masculino', 'outro', 'prefiroNaoInformar')),
  cpf text not null check (cpf ~ '^[0-9]{11}$'),
  telefone text not null,
  cep text not null,
  endereco text not null,
  numero text not null,
  complemento text not null default '',
  cidade text not null,
  nome_endereco_principal text not null default 'Endereço principal',
  enderecos_adicionais jsonb not null default '[]'::jsonb
    check (jsonb_typeof(enderecos_adicionais) = 'array'),
  foto_perfil_path text,
  constraint usuarios_cpf_unico unique (cpf)
);

create table public.veterinarias (
  id uuid primary key references auth.users(id) on delete cascade,
  nome text not null check (length(trim(nome)) >= 2),
  data_nascimento date check (data_nascimento <= current_date),
  genero text check (genero in ('feminino', 'masculino', 'outro', 'prefiroNaoInformar')),
  telefone text not null default '',
  foto_perfil_path text
);

create function vet_private.email_confirmado()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from auth.users
    where id = (select auth.uid()) and email_confirmed_at is not null
  );
$$;

create function vet_private.eh_veterinaria()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select vet_private.email_confirmado() and exists (
    select 1 from public.veterinarias where id = (select auth.uid())
  );
$$;

revoke all on function vet_private.email_confirmado() from public, anon;
revoke all on function vet_private.eh_veterinaria() from public, anon;
grant execute on function vet_private.email_confirmado() to authenticated;
grant execute on function vet_private.eh_veterinaria() to authenticated;

alter table public.usuarios enable row level security;
alter table public.veterinarias enable row level security;
revoke all on public.usuarios, public.veterinarias from anon, authenticated;
grant select, insert, update on public.usuarios to authenticated;
grant select on public.veterinarias to authenticated;
grant update (nome, data_nascimento, genero, telefone, foto_perfil_path)
  on public.veterinarias to authenticated;

create policy usuarios_leitura on public.usuarios
  for select to authenticated
  using (id = (select auth.uid()) and vet_private.email_confirmado());
create policy usuarios_cadastro on public.usuarios
  for insert to authenticated
  with check (id = (select auth.uid()) and vet_private.email_confirmado()
    and not vet_private.eh_veterinaria());
create policy usuarios_edicao on public.usuarios
  for update to authenticated
  using (id = (select auth.uid()) and vet_private.email_confirmado())
  with check (id = (select auth.uid()) and vet_private.email_confirmado());

create policy veterinarias_leitura on public.veterinarias
  for select to authenticated
  using (id = (select auth.uid()) and vet_private.eh_veterinaria());
create policy veterinarias_edicao on public.veterinarias
  for update to authenticated
  using (id = (select auth.uid()) and vet_private.eh_veterinaria())
  with check (id = (select auth.uid()) and vet_private.eh_veterinaria());

create table public.pets (
  id uuid primary key default gen_random_uuid(),
  usuario_id uuid not null references public.usuarios(id),
  tipo text not null check (tipo in ('cachorro', 'gato')),
  nome text not null check (length(trim(nome)) > 0),
  genero text not null check (genero in ('macho', 'femea')),
  peso double precision not null check (peso > 0 and peso < 'Infinity'::double precision),
  data_nascimento date not null check (data_nascimento <= current_date),
  raca text not null check (length(trim(raca)) > 0),
  foto_perfil_path text,
  arquivado_em timestamptz,
  unique (id, usuario_id)
);

create table public.agendamentos (
  id uuid primary key default gen_random_uuid(),
  usuario_id uuid not null references public.usuarios(id),
  pet_id uuid not null,
  data date not null,
  horario time without time zone not null,
  servicos jsonb not null check (
    jsonb_typeof(servicos) = 'array' and jsonb_array_length(servicos) > 0
  ),
  convenio text not null check (convenio in ('petlove', 'doglife', 'particular')),
  endereco text not null default '',
  descricao text not null default '',
  status text not null default 'ativo' check (status in ('ativo', 'cancelado')),
  criado_em timestamptz not null default now(),
  foreign key (pet_id, usuario_id) references public.pets(id, usuario_id)
);

create unique index agendamentos_horario_ocupado
  on public.agendamentos (data, horario) where status = 'ativo';
create index agendamentos_por_pet on public.agendamentos (pet_id, data, horario);
create index agendamentos_por_usuario on public.agendamentos (usuario_id, data, horario);

alter table public.pets enable row level security;
alter table public.agendamentos enable row level security;
revoke all on public.pets, public.agendamentos from anon, authenticated;
grant select, insert on public.pets to authenticated;
grant update (tipo, nome, genero, peso, data_nascimento, raca, foto_perfil_path)
  on public.pets to authenticated;
grant select on public.agendamentos to authenticated;

create policy agendamentos_leitura on public.agendamentos
  for select to authenticated
  using (vet_private.email_confirmado()
    and (usuario_id = (select auth.uid()) or vet_private.eh_veterinaria()));
create policy pets_leitura on public.pets
  for select to authenticated
  using (vet_private.email_confirmado() and (
    usuario_id = (select auth.uid()) or (
      vet_private.eh_veterinaria() and exists (
        select 1 from public.agendamentos a where a.pet_id = pets.id
      )
    )
  ));
create policy pets_cadastro on public.pets
  for insert to authenticated
  with check (usuario_id = (select auth.uid()) and vet_private.email_confirmado()
    and arquivado_em is null);
create policy pets_edicao on public.pets
  for update to authenticated
  using (usuario_id = (select auth.uid()) and arquivado_em is null
    and vet_private.email_confirmado())
  with check (usuario_id = (select auth.uid()) and arquivado_em is null
    and vet_private.email_confirmado());

create view public.agendamentos_com_status
with (security_invoker = true)
as select
  id, usuario_id, pet_id, data, horario, servicos, convenio, endereco, descricao,
  case
    when status = 'cancelado' then 'cancelado'
    when ((data + horario) at time zone 'America/Sao_Paulo') + interval '1 hour' <= now()
      then 'concluido'
    else 'ativo'
  end as status,
  criado_em
from public.agendamentos;
revoke all on public.agendamentos_com_status from anon, authenticated;
grant select on public.agendamentos_com_status to authenticated;

create function public.horarios_ocupados(p_data date)
returns table (horario time without time zone)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null or not vet_private.email_confirmado() then
    raise exception 'Autenticação com e-mail confirmado necessária.' using errcode = '42501';
  end if;
  return query
    select a.horario from public.agendamentos a
    where a.data = p_data and a.status = 'ativo'
    order by a.horario;
end;
$$;

create function public.criar_agendamento(
  p_pet_id uuid, p_data date, p_horario time without time zone,
  p_servicos jsonb, p_convenio text, p_endereco text, p_descricao text
)
returns public.agendamentos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_resultado public.agendamentos;
begin
  if (select auth.uid()) is null or not vet_private.email_confirmado() then
    raise exception 'Autenticação com e-mail confirmado necessária.' using errcode = '42501';
  end if;
  perform 1 from public.pets
    where id = p_pet_id and usuario_id = (select auth.uid()) and arquivado_em is null
    for update;
  if not found then
    raise exception 'Pet não encontrado ou arquivado.' using errcode = 'P0001';
  end if;
  if p_data is null or p_horario is null or
      ((p_data + p_horario) at time zone 'America/Sao_Paulo') <= now() then
    raise exception 'Este horário já passou.' using errcode = 'P0001';
  end if;
  if p_horario <> date_trunc('minute', p_horario::interval)::time then
    raise exception 'Horário inválido.' using errcode = '22023';
  end if;
  if p_servicos is null or jsonb_typeof(p_servicos) <> 'array' then
    raise exception 'Selecione pelo menos um serviço.' using errcode = '22023';
  end if;
  if jsonb_array_length(p_servicos) = 0 or exists (
    select 1 from jsonb_array_elements(p_servicos) s
    where jsonb_typeof(s) <> 'object'
      or coalesce(trim(s->>'id'), '') = ''
      or coalesce(trim(s->>'nome'), '') = ''
      or coalesce(s->>'categoria', '') not in ('exames', 'vacinas', 'microchipagem', 'atestados')
  ) or (
    select count(*) <> count(distinct s->>'id') from jsonb_array_elements(p_servicos) s
  ) then
    raise exception 'Serviços inválidos ou repetidos.' using errcode = '22023';
  end if;
  insert into public.agendamentos
    (usuario_id, pet_id, data, horario, servicos, convenio, endereco, descricao)
  values
    ((select auth.uid()), p_pet_id, p_data, p_horario, p_servicos,
     p_convenio, coalesce(p_endereco, ''), coalesce(p_descricao, ''))
  returning * into v_resultado;
  return v_resultado;
end;
$$;

create function public.cancelar_agendamento(p_id uuid)
returns public.agendamentos
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_agendamento public.agendamentos;
begin
  if (select auth.uid()) is null or not vet_private.email_confirmado() then
    raise exception 'Autenticação com e-mail confirmado necessária.' using errcode = '42501';
  end if;
  select * into v_agendamento from public.agendamentos
    where id = p_id and usuario_id = (select auth.uid()) for update;
  if not found then
    raise exception 'Agendamento não encontrado.' using errcode = 'P0001';
  end if;
  if v_agendamento.status <> 'ativo' or now() >=
      ((v_agendamento.data + v_agendamento.horario) at time zone 'America/Sao_Paulo')
      - interval '30 minutes' then
    raise exception 'O prazo de cancelamento terminou.' using errcode = 'P0001';
  end if;
  update public.agendamentos set status = 'cancelado' where id = p_id
    returning * into v_agendamento;
  return v_agendamento;
end;
$$;

create function public.arquivar_pet(p_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null or not vet_private.email_confirmado() then
    raise exception 'Autenticação com e-mail confirmado necessária.' using errcode = '42501';
  end if;
  perform 1 from public.pets
    where id = p_id and usuario_id = (select auth.uid()) and arquivado_em is null
    for update;
  if not found then
    raise exception 'Pet não encontrado.' using errcode = 'P0001';
  end if;
  if exists (
    select 1 from public.agendamentos a
    where a.pet_id = p_id and a.status = 'ativo'
      and ((a.data + a.horario) at time zone 'America/Sao_Paulo') + interval '1 hour' > now()
  ) then
    raise exception 'Não é possível excluir um pet com agendamentos ativos.' using errcode = 'P0001';
  end if;
  update public.pets set arquivado_em = now() where id = p_id;
end;
$$;

create table public.vacinas (
  usuario_id uuid not null references public.usuarios(id),
  pet_id uuid not null,
  servico_id text not null check (length(trim(servico_id)) > 0),
  aplicada_em date,
  proxima_em date,
  aplicacao_da_proxima date,
  primary key (usuario_id, pet_id, servico_id),
  foreign key (pet_id, usuario_id) references public.pets(id, usuario_id)
);
alter table public.vacinas enable row level security;
revoke all on public.vacinas from anon, authenticated;
grant select, insert, update, delete on public.vacinas to authenticated;
create policy vacinas_usuario on public.vacinas
  for all to authenticated
  using (usuario_id = (select auth.uid()) and vet_private.email_confirmado())
  with check (usuario_id = (select auth.uid()) and vet_private.email_confirmado());

create table public.mensagens (
  id bigint generated always as identity primary key,
  usuario_id uuid not null references public.usuarios(id),
  autor_id uuid not null references auth.users(id),
  texto text not null check (length(trim(texto)) between 1 and 4000),
  criada_em timestamptz not null default now(),
  lida_em timestamptz
);
create index mensagens_por_conversa on public.mensagens (usuario_id, criada_em, id);
create index mensagens_nao_lidas on public.mensagens (usuario_id)
  where lida_em is null;

create function vet_private.conversa_iniciada(p_usuario_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select vet_private.eh_veterinaria() and exists (
    select 1 from public.mensagens
    where usuario_id = p_usuario_id and autor_id = usuario_id
  );
$$;
revoke all on function vet_private.conversa_iniciada(uuid) from public, anon;
grant execute on function vet_private.conversa_iniciada(uuid) to authenticated;

alter table public.mensagens enable row level security;
revoke all on public.mensagens from anon, authenticated;
grant select on public.mensagens to authenticated;
grant insert (usuario_id, autor_id, texto) on public.mensagens to authenticated;
grant usage, select on sequence public.mensagens_id_seq to authenticated;

create policy mensagens_leitura on public.mensagens
  for select to authenticated
  using (vet_private.email_confirmado()
    and (usuario_id = (select auth.uid()) or vet_private.eh_veterinaria()));
create policy mensagens_envio on public.mensagens
  for insert to authenticated
  with check (
    vet_private.email_confirmado() and autor_id = (select auth.uid()) and (
      (usuario_id = (select auth.uid()) and not vet_private.eh_veterinaria())
      or vet_private.conversa_iniciada(usuario_id)
    )
  );

create function public.marcar_mensagens_lidas(p_usuario_id uuid)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_total integer;
begin
  if (select auth.uid()) is null or p_usuario_id is null or not vet_private.email_confirmado()
      or (p_usuario_id <> (select auth.uid()) and not vet_private.eh_veterinaria()) then
    raise exception 'Acesso não autorizado.' using errcode = '42501';
  end if;
  update public.mensagens set lida_em = now()
    where usuario_id = p_usuario_id and lida_em is null
      and ((vet_private.eh_veterinaria() and autor_id = p_usuario_id)
        or (not vet_private.eh_veterinaria() and autor_id <> p_usuario_id));
  get diagnostics v_total = row_count;
  return v_total;
end;
$$;

create function public.listar_conversas_veterinaria()
returns table (usuario_id uuid, nome text, ultima_mensagem text,
  ultima_mensagem_em timestamptz, nao_lidas bigint)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not vet_private.eh_veterinaria() then
    raise exception 'Acesso não autorizado.' using errcode = '42501';
  end if;
  return query
    select u.id, u.nome, ultima.texto, ultima.criada_em,
      (select count(*) from public.mensagens m
       where m.usuario_id = u.id and m.autor_id = u.id and m.lida_em is null)
    from public.usuarios u
    cross join lateral (
      select m.texto, m.criada_em from public.mensagens m
      where m.usuario_id = u.id and m.autor_id = u.id
      order by m.criada_em desc, m.id desc limit 1
    ) ultima
    order by ultima.criada_em desc, u.id;
end;
$$;

create function public.dados_usuario_agendamento(p_usuario_id uuid)
returns table (id uuid, nome text, telefone text, email text)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not vet_private.eh_veterinaria() then
    raise exception 'Acesso não autorizado.' using errcode = '42501';
  end if;
  return query
    select u.id, u.nome, u.telefone, a.email::text
    from public.usuarios u join auth.users a on a.id = u.id
    where u.id = p_usuario_id and exists (
      select 1 from public.agendamentos ag where ag.usuario_id = u.id
    );
end;
$$;

revoke all on function public.criar_agendamento(uuid, date, time without time zone, jsonb, text, text, text) from public, anon;
revoke all on function public.horarios_ocupados(date) from public, anon;
revoke all on function public.cancelar_agendamento(uuid) from public, anon;
revoke all on function public.arquivar_pet(uuid) from public, anon;
revoke all on function public.marcar_mensagens_lidas(uuid) from public, anon;
revoke all on function public.listar_conversas_veterinaria() from public, anon;
revoke all on function public.dados_usuario_agendamento(uuid) from public, anon;
grant execute on function public.criar_agendamento(uuid, date, time without time zone, jsonb, text, text, text) to authenticated;
grant execute on function public.horarios_ocupados(date) to authenticated;
grant execute on function public.cancelar_agendamento(uuid) to authenticated;
grant execute on function public.arquivar_pet(uuid) to authenticated;
grant execute on function public.marcar_mensagens_lidas(uuid) to authenticated;
grant execute on function public.listar_conversas_veterinaria() to authenticated;
grant execute on function public.dados_usuario_agendamento(uuid) to authenticated;

commit;
