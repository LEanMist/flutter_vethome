begin;

alter table public.usuarios add column versao bigint not null default 1;
alter table public.pets add column versao bigint not null default 1;
alter table public.veterinarias add column versao bigint not null default 1;

create function vet_private.incrementar_versao()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.versao := old.versao + 1;
  return new;
end;
$$;

create trigger usuarios_versao before update on public.usuarios
for each row execute function vet_private.incrementar_versao();
create trigger pets_versao before update on public.pets
for each row execute function vet_private.incrementar_versao();
create trigger veterinarias_versao before update on public.veterinarias
for each row execute function vet_private.incrementar_versao();

commit;
