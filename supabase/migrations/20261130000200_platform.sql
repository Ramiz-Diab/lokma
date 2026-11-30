-- Supabase platform wiring: Realtime for live orders/chat, Storage for photos.
-- Guarded so the core schema can also be tested on plain Postgres.

do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    alter publication supabase_realtime add table public.orders, public.messages, public.dish_days;
  end if;
end $$;

do $$
begin
  if exists (select 1 from information_schema.schemata where schema_name = 'storage') then
    insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
    values ('photos', 'photos', true, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
    on conflict (id) do nothing;

    -- Path convention: <kitchen_id>/<anything>.jpg; only that kitchen's owner may write.
    execute $p$
      create policy photos_owner_insert on storage.objects for insert to authenticated
        with check (bucket_id = 'photos'
                    and public.owns_kitchen(((storage.foldername(name))[1])::uuid))
    $p$;
    execute $p$
      create policy photos_owner_update on storage.objects for update to authenticated
        using (bucket_id = 'photos'
               and public.owns_kitchen(((storage.foldername(name))[1])::uuid))
    $p$;
    execute $p$
      create policy photos_owner_delete on storage.objects for delete to authenticated
        using (bucket_id = 'photos'
               and public.owns_kitchen(((storage.foldername(name))[1])::uuid))
    $p$;
  end if;
end $$;
