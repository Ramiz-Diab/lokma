-- Admin tooling: problem reports, kitchen moderation data, and monthly statements.

create type public.report_reason as enum ('food_quality', 'allergy', 'no_show', 'late', 'behaviour', 'hygiene', 'other');
create type public.report_status as enum ('open', 'resolved');

create table public.reports (
  id           uuid primary key default gen_random_uuid(),
  reporter_id  uuid not null default auth.uid() references public.profiles (id),
  order_id     uuid references public.orders (id) on delete set null,
  kitchen_id   uuid references public.kitchens (id) on delete set null,
  reason       public.report_reason not null,
  body         text not null default '' check (char_length(body) <= 1000),
  status       public.report_status not null default 'open',
  admin_note   text not null default '' check (char_length(admin_note) <= 1000),
  created_at   timestamptz not null default now(),
  resolved_at  timestamptz,
  resolved_by  uuid references public.profiles (id)
);
create index reports_status_idx on public.reports (status, created_at desc);
alter table public.reports enable row level security;

-- Report about one of your own orders. The kitchen is taken from the order.
create or replace function public.submit_report(p_order_id uuid, p_reason public.report_reason, p_body text default '')
returns public.reports
language plpgsql security definer set search_path = public, pg_temp
as $$
declare
  v_order public.orders;
  v_r public.reports;
begin
  select * into v_order from public.orders where id = p_order_id;
  if not found or not public.is_order_party(p_order_id) then
    raise exception 'LOKMA_FORBIDDEN' using errcode = '42501';
  end if;
  insert into public.reports (reporter_id, order_id, kitchen_id, reason, body)
  values (auth.uid(), p_order_id, v_order.kitchen_id, p_reason, left(coalesce(p_body, ''), 1000))
  returning * into v_r;
  return v_r;
end $$;

create or replace function public.admin_resolve_report(p_report_id uuid, p_note text default '')
returns public.reports
language plpgsql security definer set search_path = public, pg_temp
as $$
declare v_r public.reports;
begin
  if not public.is_admin() then
    raise exception 'LOKMA_FORBIDDEN' using errcode = '42501';
  end if;
  update public.reports
     set status = 'resolved', admin_note = left(coalesce(p_note, ''), 1000),
         resolved_at = now(), resolved_by = auth.uid()
   where id = p_report_id
  returning * into v_r;
  return v_r;
end $$;

grant select on public.reports to authenticated;
create policy reports_select on public.reports for select to authenticated
  using (reporter_id = auth.uid() or public.is_admin());

-- Dashboard numbers for the admin home.
create or replace function public.admin_overview()
returns table (pending_kitchens integer, approved_kitchens integer, orders_today integer,
               open_orders integer, open_reports integer, customers integer)
language plpgsql stable security definer set search_path = public, pg_temp
as $$
begin
  if not public.is_admin() then
    raise exception 'LOKMA_FORBIDDEN' using errcode = '42501';
  end if;
  return query select
    (select count(*)::integer from public.kitchens where status = 'pending'),
    (select count(*)::integer from public.kitchens where status = 'approved'),
    (select count(*)::integer from public.orders where for_day = public.il_today() and status not in ('rejected', 'cancelled')),
    (select count(*)::integer from public.orders where status in ('sent', 'accepted', 'ready')),
    (select count(*)::integer from public.reports where status = 'open'),
    (select count(distinct customer_id)::integer from public.orders);
end $$;

-- Monthly statement per kitchen. Fees are computed at the rate passed in (basis points),
-- so the beta can run at 0% and the business can later test a rate without code changes.
create or replace function public.admin_monthly_statement(p_month date, p_fee_bps integer default 0)
returns table (kitchen_id uuid, kitchen_name text, town text, completed_orders integer,
               gross_agorot bigint, fee_agorot bigint, declined integer, cancelled integer, no_shows integer)
language plpgsql stable security definer set search_path = public, pg_temp
as $$
declare
  v_from date := date_trunc('month', p_month)::date;
  v_to date := (date_trunc('month', p_month) + interval '1 month')::date;
begin
  if not public.is_admin() then
    raise exception 'LOKMA_FORBIDDEN' using errcode = '42501';
  end if;
  if p_fee_bps < 0 or p_fee_bps > 3000 then
    raise exception 'LOKMA_BAD_INPUT';
  end if;
  return query
  select k.id, k.name, k.town,
         count(*) filter (where o.status = 'picked_up')::integer,
         coalesce(sum(o.subtotal_agorot) filter (where o.status = 'picked_up'), 0)::bigint,
         -- Fee on food only (not the cook's delivery fee), rounded to whole agorot.
         round(coalesce(sum(o.subtotal_agorot) filter (where o.status = 'picked_up'), 0) * p_fee_bps / 10000.0)::bigint,
         count(*) filter (where o.status = 'rejected')::integer,
         count(*) filter (where o.status = 'cancelled')::integer,
         count(*) filter (where o.status = 'cancelled' and exists (
           select 1 from public.order_events e
            where e.order_id = o.id and e.from_status = 'ready' and e.to_status = 'cancelled'))::integer
    from public.kitchens k
    join public.orders o on o.kitchen_id = k.id and o.for_day >= v_from and o.for_day < v_to
   group by k.id, k.name, k.town
   order by 5 desc;
end $$;

revoke all on function public.submit_report(uuid, public.report_reason, text),
                       public.admin_resolve_report(uuid, text),
                       public.admin_overview(),
                       public.admin_monthly_statement(date, integer) from public;
grant execute on function public.submit_report(uuid, public.report_reason, text),
                          public.admin_resolve_report(uuid, text),
                          public.admin_overview(),
                          public.admin_monthly_statement(date, integer) to authenticated;
