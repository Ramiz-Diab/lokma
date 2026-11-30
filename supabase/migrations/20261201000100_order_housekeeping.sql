-- Housekeeping so no order is left hanging forever.
-- An order still 'sent' (never answered by the kitchen) after its day has passed is
-- cancelled automatically and logged, so the customer sees a clear final state.

create or replace function public.expire_stale_orders()
returns integer
language plpgsql security definer set search_path = public, pg_temp
as $$
declare
  n integer;
begin
  with stale as (
    select id from public.orders
     where status = 'sent' and for_day < public.il_today()
       for update skip locked
  ), upd as (
    update public.orders o set status = 'cancelled'
      from stale s where o.id = s.id
    returning o.id
  )
  insert into public.order_events (order_id, actor_id, from_status, to_status)
  select id, null, 'sent', 'cancelled' from upd;
  get diagnostics n = row_count;
  return n;
end $$;

revoke all on function public.expire_stale_orders() from public, anon, authenticated;

-- Run every 15 minutes where pg_cron is available (it is on Supabase).
do $$
begin
  if exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    create extension if not exists pg_cron;
    perform cron.schedule('lokma-expire-stale-orders', '*/15 * * * *',
                          'select public.expire_stale_orders()');
  end if;
end $$;
