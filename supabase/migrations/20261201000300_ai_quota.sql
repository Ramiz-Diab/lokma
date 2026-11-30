-- AI usage caps, so Gemini costs stay inside the monthly budget.
-- One row per (user, day). Guests share a single bucket (the nil UUID).

create table public.ai_usage (
  user_id  uuid not null,
  day      date not null default public.il_today(),
  calls    integer not null default 0,
  primary key (user_id, day)
);
alter table public.ai_usage enable row level security;
-- No client access to the table itself; only through ai_take_quota().

-- Atomically consumes one AI call. Returns false when the daily cap is reached.
-- Signed-in users: p_user_limit per day. Guests: p_guest_limit per day in total.
create or replace function public.ai_take_quota(p_user_limit integer default 60, p_guest_limit integer default 300)
returns boolean
language plpgsql security definer set search_path = public, pg_temp
as $$
declare
  v_user uuid := coalesce(auth.uid(), '00000000-0000-0000-0000-000000000000'::uuid);
  v_limit integer := case when auth.uid() is null then p_guest_limit else p_user_limit end;
  v_calls integer;
begin
  insert into public.ai_usage (user_id, day, calls) values (v_user, public.il_today(), 1)
  on conflict (user_id, day) do update set calls = public.ai_usage.calls + 1
  returning calls into v_calls;
  if v_calls > v_limit then
    update public.ai_usage set calls = calls - 1 where user_id = v_user and day = public.il_today();
    return false;
  end if;
  return true;
end $$;

revoke all on function public.ai_take_quota(integer, integer) from public;
grant execute on function public.ai_take_quota(integer, integer) to anon, authenticated;

-- Sales history per dish and weekday for the cook's demand forecast (own kitchen only).
create or replace function public.kitchen_sales_stats(p_days integer default 28)
returns table (dish_id uuid, dish_name text, weekday integer, days_cooked integer, portions_sold integer, portions_made integer)
language sql stable security definer set search_path = public, pg_temp
as $$
  select d.id, d.name, extract(isodow from dd.day)::integer,
         count(*)::integer,
         sum(dd.portions_total - dd.portions_left)::integer,
         sum(dd.portions_total)::integer
    from public.dishes d
    join public.kitchens k on k.id = d.kitchen_id and k.owner_id = auth.uid()
    join public.dish_days dd on dd.dish_id = d.id
   where dd.day >= public.il_today() - least(greatest(p_days, 7), 90)
     and dd.day < public.il_today()
   group by d.id, d.name, extract(isodow from dd.day)
$$;

revoke all on function public.kitchen_sales_stats(integer) from public;
grant execute on function public.kitchen_sales_stats(integer) to authenticated;
