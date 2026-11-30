begin;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('vethome-fotos', 'vethome-fotos', false, 5242880,
  array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update set
  public = false,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

create policy fotos_leitura on storage.objects
  for select to authenticated
  using (
    bucket_id = 'vethome-fotos' and vet_private.email_confirmado() and (
      (storage.foldername(name))[1] = (select auth.uid())::text
      or (
        vet_private.eh_veterinaria()
        and (storage.foldername(name))[2] = 'pets'
        and exists (
          select 1 from public.pets p
          where p.id::text = (storage.foldername(name))[3]
            and p.usuario_id::text = (storage.foldername(name))[1]
            and exists (select 1 from public.agendamentos a where a.pet_id = p.id)
        )
      )
    )
  );

create policy fotos_insercao on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'vethome-fotos' and vet_private.email_confirmado()
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and (
      (array_length(storage.foldername(name), 1) = 2
        and (storage.foldername(name))[2] = 'perfil')
      or (
        array_length(storage.foldername(name), 1) = 3
        and (storage.foldername(name))[2] = 'pets'
        and exists (
          select 1 from public.pets p
          where p.id::text = (storage.foldername(name))[3]
            and p.usuario_id = (select auth.uid())
            and p.arquivado_em is null
        )
      )
    )
  );

create policy fotos_exclusao on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'vethome-fotos' and vet_private.email_confirmado()
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

commit;
