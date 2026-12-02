-- Account deletion (required by Google Play and the App Store).
-- Personal data is erased; order records stay for bookkeeping, detached from the person.
-- Flow: the delete-account Edge Function calls prepare_account_deletion() as the user,
-- then deletes the auth user with the service role. Foreign keys below make that delete
-- detach (set null) instead of failing or cascading into business records.

alter table public.orders alter column customer_id drop not null;
alter table public.orders drop constraint orders_customer_id_fkey,
  add constraint orders_customer_id_fkey foreign key (customer_id) references public.profiles (id) on delete set null;

alter table public.kitchens alter column owner_id drop not null;
alter table public.kitchens drop constraint kitchens_owner_id_fkey,
  add constraint kitchens_owner_id_fkey foreign key (owner_id) references public.profiles (id) on delete set null;

alter table public.messages alter column sender_id drop not null;
alter table public.messages drop constraint messages_sender_id_fkey,
  add constraint messages_sender_id_fkey foreign key (sender_id) references public.profiles (id) on delete set null;

alter table public.reviews alter column customer_id drop not null;
alter table public.reviews drop constraint reviews_customer_id_fkey,
  add constraint reviews_customer_id_fkey foreign key (customer_id) references public.profiles (id) on delete set null;

alter table public.reports alter column reporter_id drop not null;
alter table public.reports drop constraint reports_reporter_id_fkey,
  add constraint reports_reporter_id_fkey foreign key (reporter_id) references public.profiles (id) on delete set null;
alter table public.reports drop constraint reports_resolved_by_fkey,
  add constraint reports_resolved_by_fkey foreign key (resolved_by) references public.profiles (id) on delete set null;

-- Safety net: however an owner disappears (app flow or a manual delete in the dashboard),
-- an ownerless kitchen is closed so its dishes can never be ordered.
create or replace function public.close_orphaned_kitchen()
returns trigger language plpgsql
as $$
begin
  if new.owner_id is null and old.owner_id is not null then
    new.status := 'suspended';
  end if;
  return new;
end $$;

create trigger kitchens_close_orphaned before update of owner_id on public.kitchens
  for each row execute function public.close_orphaned_kitchen();

-- Erases the caller's personal data. Refuses while the caller has orders in progress,
-- so nobody is left waiting for food or for a customer.
create or replace function public.prepare_account_deletion()
returns void
language plpgsql security definer set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'LOKMA_AUTH_REQUIRED' using errcode = '42501';
  end if;
  if exists (
    select 1 from public.orders o
     where o.status in ('sent', 'accepted', 'ready')
       and (o.customer_id = v_uid
            or o.kitchen_id in (select id from public.kitchens where owner_id = v_uid))
  ) then
    raise exception 'LOKMA_OPEN_ORDERS';
  end if;

  -- As a customer: remove name and delivery addresses from past orders.
  update public.orders
     set customer_name = '',
         delivery_address = case when delivery_address is null then null else '—' end
   where customer_id = v_uid;

  -- Chat messages the user wrote.
  update public.messages set body = '—' where sender_id = v_uid;

  -- As a cook: the kitchen is closed and stripped of identifying details.
  update public.dishes set is_active = false, photo_path = null
   where kitchen_id in (select id from public.kitchens where owner_id = v_uid);
  delete from public.kitchen_private
   where kitchen_id in (select id from public.kitchens where owner_id = v_uid);
  update public.kitchens
     set status = 'suspended', name = 'مطبخ محذوف', bio = '', photo_path = null,
         approx_lat = null, approx_lng = null
   where owner_id = v_uid;

  update public.profiles set full_name = '', town = null where id = v_uid;
end $$;

revoke all on function public.prepare_account_deletion() from public;
grant execute on function public.prepare_account_deletion() to authenticated;
