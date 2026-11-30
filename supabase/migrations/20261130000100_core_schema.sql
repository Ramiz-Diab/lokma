-- Lokma core schema: profiles, kitchens, dishes, daily portions, orders, chat, reviews.
-- Security model: Row Level Security on every table. Order writes go only through
-- SECURITY DEFINER RPCs so the invariants below cannot be bypassed from the client.
--
-- Invariants enforced here:
--   1. No overselling: place_order() locks dish_days rows (FOR UPDATE) before decrementing.
--   2. No lost/duplicate orders: idempotency key per customer; every status change is logged.
--   3. Allergens: a dish is only public once the cook confirmed allergens; editing
--      allergens/ingredients without re-confirming hides it again.
--   4. Privacy: exact kitchen address lives in kitchen_private; a customer can read it only
--      through get_pickup_address() once their order is accepted.

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------------
-- Types
-- ---------------------------------------------------------------------------
create type public.kitchen_status as enum ('pending', 'approved', 'suspended');
create type public.order_status as enum ('sent', 'accepted', 'rejected', 'ready', 'picked_up', 'cancelled');
create type public.fulfilment as enum ('pickup', 'delivery');
create type public.allergen as enum (
  'gluten', 'dairy', 'eggs', 'fish', 'shellfish', 'peanuts',
  'tree_nuts', 'soy', 'sesame', 'celery', 'mustard', 'sulphites'
);
create type public.dish_tag as enum (
  'light', 'healthy', 'vegetarian', 'vegan', 'sweet', 'hearty',
  'meat', 'chicken', 'fish', 'traditional', 'spicy'
);

-- ---------------------------------------------------------------------------
-- Helpers
-- ---------------------------------------------------------------------------
create or replace function public.il_today()
returns date language sql stable
as $$ select (now() at time zone 'Asia/Jerusalem')::date $$;

create or replace function public.touch_updated_at()
returns trigger language plpgsql
as $$ begin new.updated_at := now(); return new; end $$;

-- ---------------------------------------------------------------------------
-- Profiles (one per auth user)
-- ---------------------------------------------------------------------------
create table public.profiles (
  id          uuid primary key references auth.users (id) on delete cascade,
  full_name   text not null default '' check (char_length(full_name) <= 80),
  locale      text not null default 'ar' check (locale in ('ar', 'he', 'en')),
  town        text check (char_length(town) <= 60),
  is_admin    boolean not null default false,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
create trigger profiles_touch before update on public.profiles
  for each row execute function public.touch_updated_at();

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public, pg_temp
as $$
begin
  insert into public.profiles (id) values (new.id) on conflict do nothing;
  return new;
end $$;

create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = public, pg_temp
as $$ select coalesce((select p.is_admin from public.profiles p where p.id = auth.uid()), false) $$;

-- ---------------------------------------------------------------------------
-- Kitchens
-- ---------------------------------------------------------------------------
create table public.kitchens (
  id                   uuid primary key default gen_random_uuid(),
  owner_id             uuid not null unique references public.profiles (id) on delete cascade,
  name                 text not null check (char_length(name) between 2 and 60),
  bio                  text not null default '' check (char_length(bio) <= 500),
  town                 text not null check (char_length(town) between 2 and 60),
  -- Approximate location only (about 100 m precision) for distance sorting.
  approx_lat           numeric(6, 3) check (approx_lat between 29 and 34),
  approx_lng           numeric(6, 3) check (approx_lng between 34 and 36),
  delivers             boolean not null default false,
  delivery_fee_agorot  integer not null default 0 check (delivery_fee_agorot between 0 and 10000),
  status               public.kitchen_status not null default 'pending',
  rating_avg           numeric(3, 2) not null default 0,
  rating_count         integer not null default 0,
  photo_path           text,
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now()
);
create index kitchens_status_town_idx on public.kitchens (status, town);
create trigger kitchens_touch before update on public.kitchens
  for each row execute function public.touch_updated_at();

create table public.kitchen_private (
  kitchen_id    uuid primary key references public.kitchens (id) on delete cascade,
  address       text not null check (char_length(address) between 3 and 300),
  pickup_notes  text not null default '' check (char_length(pickup_notes) <= 300)
);

create or replace function public.owns_kitchen(k uuid)
returns boolean language sql stable security definer set search_path = public, pg_temp
as $$ select exists (select 1 from public.kitchens where id = k and owner_id = auth.uid()) $$;

-- ---------------------------------------------------------------------------
-- Dishes and daily portions
-- ---------------------------------------------------------------------------
create table public.dishes (
  id                      uuid primary key default gen_random_uuid(),
  kitchen_id              uuid not null references public.kitchens (id) on delete cascade,
  name                    text not null check (char_length(name) between 2 and 80),
  description             text not null default '' check (char_length(description) <= 1000),
  ingredients             text not null default '' check (char_length(ingredients) <= 500),
  price_agorot            integer not null check (price_agorot between 100 and 100000),
  tags                    public.dish_tag[] not null default '{}',
  allergens               public.allergen[] not null default '{}',
  allergens_confirmed_at  timestamptz,
  photo_path              text,
  is_active               boolean not null default true,
  created_at              timestamptz not null default now(),
  updated_at              timestamptz not null default now()
);
create index dishes_kitchen_idx on public.dishes (kitchen_id);
create trigger dishes_touch before update on public.dishes
  for each row execute function public.touch_updated_at();

-- Allergen confirmation guard: the server stamps the time, and any change to
-- allergens/ingredients that is not accompanied by a fresh confirmation clears it.
create or replace function public.guard_allergen_confirmation()
returns trigger language plpgsql
as $$
begin
  if tg_op = 'INSERT' then
    if new.allergens_confirmed_at is not null then
      new.allergens_confirmed_at := now();
    end if;
    return new;
  end if;

  if new.allergens_confirmed_at is distinct from old.allergens_confirmed_at then
    if new.allergens_confirmed_at is not null then
      new.allergens_confirmed_at := now();
    end if;
  elsif new.allergens is distinct from old.allergens
     or new.ingredients is distinct from old.ingredients then
    new.allergens_confirmed_at := null;
  end if;
  return new;
end $$;

create trigger dishes_allergen_guard before insert or update on public.dishes
  for each row execute function public.guard_allergen_confirmation();

create table public.dish_days (
  dish_id         uuid not null references public.dishes (id) on delete cascade,
  day             date not null,
  portions_total  integer not null check (portions_total between 0 and 500),
  portions_left   integer not null check (portions_left >= 0),
  primary key (dish_id, day),
  check (portions_left <= portions_total)
);
create index dish_days_day_idx on public.dish_days (day);

-- A dish is publicly orderable when it is active, allergen-confirmed and its kitchen is approved.
create or replace function public.dish_is_public(d uuid)
returns boolean language sql stable security definer set search_path = public, pg_temp
as $$
  select exists (
    select 1 from public.dishes x
    join public.kitchens k on k.id = x.kitchen_id
    where x.id = d and x.is_active and x.allergens_confirmed_at is not null and k.status = 'approved'
  )
$$;

-- Cook sets how many portions they will cook for a day (today .. +7 days).
-- Portions already sold are preserved: the new total cannot go below them.
create or replace function public.set_dish_day(p_dish_id uuid, p_day date, p_portions_total integer)
returns public.dish_days
language plpgsql security definer set search_path = public, pg_temp
as $$
declare
  v_kitchen uuid;
  v_row public.dish_days;
  v_sold integer;
begin
  select kitchen_id into v_kitchen from public.dishes where id = p_dish_id;
  if v_kitchen is null or not public.owns_kitchen(v_kitchen) then
    raise exception 'LOKMA_FORBIDDEN' using errcode = '42501';
  end if;
  if p_day < public.il_today() or p_day > public.il_today() + 7 then
    raise exception 'LOKMA_BAD_DAY';
  end if;
  if p_portions_total < 0 or p_portions_total > 500 then
    raise exception 'LOKMA_BAD_PORTIONS';
  end if;

  select * into v_row from public.dish_days where dish_id = p_dish_id and day = p_day for update;
  if not found then
    insert into public.dish_days (dish_id, day, portions_total, portions_left)
    values (p_dish_id, p_day, p_portions_total, p_portions_total)
    returning * into v_row;
    return v_row;
  end if;

  v_sold := v_row.portions_total - v_row.portions_left;
  if p_portions_total < v_sold then
    raise exception 'LOKMA_BELOW_SOLD:%', v_sold;
  end if;
  update public.dish_days
     set portions_total = p_portions_total,
         portions_left = p_portions_total - v_sold
   where dish_id = p_dish_id and day = p_day
  returning * into v_row;
  return v_row;
end $$;

-- ---------------------------------------------------------------------------
-- Orders
-- ---------------------------------------------------------------------------
create table public.orders (
  id                   uuid primary key default gen_random_uuid(),
  number               bigint generated always as identity unique,
  customer_id          uuid not null references public.profiles (id),
  customer_name        text not null default '',
  kitchen_id           uuid not null references public.kitchens (id),
  for_day              date not null,
  fulfilment           public.fulfilment not null,
  delivery_address     text check (char_length(delivery_address) <= 300),
  note                 text not null default '' check (char_length(note) <= 300),
  status               public.order_status not null default 'sent',
  subtotal_agorot      integer not null check (subtotal_agorot >= 0),
  delivery_fee_agorot  integer not null default 0 check (delivery_fee_agorot >= 0),
  total_agorot         integer not null check (total_agorot >= 0),
  idempotency_key      uuid not null,
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now(),
  unique (customer_id, idempotency_key),
  check (fulfilment = 'pickup' or delivery_address is not null)
);
create index orders_kitchen_status_idx on public.orders (kitchen_id, status, for_day);
create index orders_customer_idx on public.orders (customer_id, created_at desc);
create trigger orders_touch before update on public.orders
  for each row execute function public.touch_updated_at();

create table public.order_items (
  order_id           uuid not null references public.orders (id) on delete cascade,
  dish_id            uuid not null references public.dishes (id),
  dish_name          text not null,
  qty                integer not null check (qty between 1 and 50),
  unit_price_agorot  integer not null check (unit_price_agorot >= 0),
  primary key (order_id, dish_id)
);

create table public.order_events (
  id           bigint generated always as identity primary key,
  order_id     uuid not null references public.orders (id) on delete cascade,
  actor_id     uuid,
  from_status  public.order_status,
  to_status    public.order_status not null,
  created_at   timestamptz not null default now()
);
create index order_events_order_idx on public.order_events (order_id);

create or replace function public.is_order_party(o uuid)
returns boolean language sql stable security definer set search_path = public, pg_temp
as $$
  select exists (
    select 1 from public.orders x
    join public.kitchens k on k.id = x.kitchen_id
    where x.id = o and (x.customer_id = auth.uid() or k.owner_id = auth.uid())
  )
$$;

-- place_order: atomic, idempotent, never oversells.
-- p_items: [{"dish_id": "...", "qty": 2}, ...]
create or replace function public.place_order(
  p_kitchen_id uuid,
  p_for_day date,
  p_fulfilment public.fulfilment,
  p_items jsonb,
  p_idempotency_key uuid,
  p_note text default '',
  p_delivery_address text default null
)
returns public.orders
language plpgsql security definer set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_existing public.orders;
  v_kitchen public.kitchens;
  v_order public.orders;
  v_item record;
  v_dish public.dishes;
  v_left integer;
  v_subtotal integer := 0;
  v_fee integer := 0;
begin
  if v_uid is null then
    raise exception 'LOKMA_AUTH_REQUIRED' using errcode = '42501';
  end if;

  -- Idempotency: a retried request returns the original order.
  select * into v_existing from public.orders
   where customer_id = v_uid and idempotency_key = p_idempotency_key;
  if found then
    return v_existing;
  end if;

  select * into v_kitchen from public.kitchens where id = p_kitchen_id;
  if not found or v_kitchen.status <> 'approved' then
    raise exception 'LOKMA_KITCHEN_UNAVAILABLE';
  end if;
  if v_kitchen.owner_id = v_uid then
    raise exception 'LOKMA_OWN_KITCHEN';
  end if;
  if p_for_day < public.il_today() or p_for_day > public.il_today() + 7 then
    raise exception 'LOKMA_BAD_DAY';
  end if;
  if p_fulfilment = 'delivery' then
    if not v_kitchen.delivers then
      raise exception 'LOKMA_NO_DELIVERY';
    end if;
    if coalesce(btrim(p_delivery_address), '') = '' then
      raise exception 'LOKMA_ADDRESS_REQUIRED';
    end if;
    v_fee := v_kitchen.delivery_fee_agorot;
  end if;
  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0
     or jsonb_array_length(p_items) > 20 then
    raise exception 'LOKMA_BAD_ITEMS';
  end if;

  insert into public.orders (
    customer_id, customer_name, kitchen_id, for_day, fulfilment, delivery_address, note,
    subtotal_agorot, delivery_fee_agorot, total_agorot, idempotency_key
  ) values (
    v_uid,
    coalesce((select full_name from public.profiles where id = v_uid), ''),
    p_kitchen_id, p_for_day, p_fulfilment,
    case when p_fulfilment = 'delivery' then btrim(p_delivery_address) end,
    left(coalesce(p_note, ''), 300),
    0, v_fee, 0, p_idempotency_key
  )
  returning * into v_order;

  -- Merge duplicate dish lines, then lock rows in a stable order to avoid deadlocks.
  for v_item in
    select (e ->> 'dish_id')::uuid as dish_id, sum((e ->> 'qty')::integer)::integer as qty
      from jsonb_array_elements(p_items) e
     group by 1
     order by 1
  loop
    if v_item.qty is null or v_item.qty < 1 or v_item.qty > 50 then
      raise exception 'LOKMA_BAD_QTY';
    end if;

    select * into v_dish from public.dishes where id = v_item.dish_id;
    if not found or v_dish.kitchen_id <> p_kitchen_id or not v_dish.is_active
       or v_dish.allergens_confirmed_at is null then
      raise exception 'LOKMA_DISH_UNAVAILABLE:%', v_item.dish_id;
    end if;

    select portions_left into v_left from public.dish_days
     where dish_id = v_item.dish_id and day = p_for_day
       for update;
    if not found or v_left < v_item.qty then
      raise exception 'LOKMA_SOLD_OUT:%:%', v_item.dish_id, coalesce(v_left, 0);
    end if;

    update public.dish_days set portions_left = portions_left - v_item.qty
     where dish_id = v_item.dish_id and day = p_for_day;

    insert into public.order_items (order_id, dish_id, dish_name, qty, unit_price_agorot)
    values (v_order.id, v_item.dish_id, v_dish.name, v_item.qty, v_dish.price_agorot);

    v_subtotal := v_subtotal + v_item.qty * v_dish.price_agorot;
  end loop;

  update public.orders
     set subtotal_agorot = v_subtotal, total_agorot = v_subtotal + v_fee
   where id = v_order.id
  returning * into v_order;

  insert into public.order_events (order_id, actor_id, from_status, to_status)
  values (v_order.id, v_uid, null, 'sent');

  return v_order;
end $$;

-- set_order_status: validates who may move an order where, restores portions
-- when an order is rejected/cancelled before the food is ready, and logs the event.
create or replace function public.set_order_status(p_order_id uuid, p_to public.order_status)
returns public.orders
language plpgsql security definer set search_path = public, pg_temp
as $$
declare
  v_uid uuid := auth.uid();
  v_order public.orders;
  v_owner uuid;
  v_from public.order_status;
  v_allowed boolean := false;
begin
  if v_uid is null then
    raise exception 'LOKMA_AUTH_REQUIRED' using errcode = '42501';
  end if;

  select * into v_order from public.orders where id = p_order_id for update;
  if not found then
    raise exception 'LOKMA_NOT_FOUND';
  end if;
  select owner_id into v_owner from public.kitchens where id = v_order.kitchen_id;
  v_from := v_order.status;

  if v_uid = v_owner then
    v_allowed := (v_from, p_to) in (
      ('sent'::public.order_status, 'accepted'::public.order_status),
      ('sent', 'rejected'),
      ('accepted', 'ready'),
      ('accepted', 'cancelled'),
      ('ready', 'picked_up'),
      ('ready', 'cancelled')
    );
  elsif v_uid = v_order.customer_id then
    v_allowed := (v_from = 'sent' and p_to = 'cancelled');
  elsif public.is_admin() then
    v_allowed := (p_to = 'cancelled' and v_from in ('sent', 'accepted', 'ready'));
  else
    raise exception 'LOKMA_FORBIDDEN' using errcode = '42501';
  end if;

  if not v_allowed then
    raise exception 'LOKMA_BAD_TRANSITION:%->%', v_from, p_to;
  end if;

  -- Food not cooked yet: give the portions back to the menu.
  if p_to in ('rejected', 'cancelled') and v_from in ('sent', 'accepted') then
    update public.dish_days d
       set portions_left = least(d.portions_total, d.portions_left + i.qty)
      from public.order_items i
     where i.order_id = v_order.id and d.dish_id = i.dish_id and d.day = v_order.for_day;
  end if;

  update public.orders set status = p_to where id = v_order.id returning * into v_order;
  insert into public.order_events (order_id, actor_id, from_status, to_status)
  values (v_order.id, v_uid, v_from, p_to);
  return v_order;
end $$;

-- Exact pickup address: only for the customer of an accepted/ready order (and the owner).
create or replace function public.get_pickup_address(p_order_id uuid)
returns text
language plpgsql stable security definer set search_path = public, pg_temp
as $$
declare
  v_order public.orders;
  v_addr text;
begin
  select * into v_order from public.orders where id = p_order_id;
  if not found then
    return null;
  end if;
  if not (
    (v_order.customer_id = auth.uid() and v_order.status in ('accepted', 'ready'))
    or public.owns_kitchen(v_order.kitchen_id)
  ) then
    return null;
  end if;
  select address into v_addr from public.kitchen_private where kitchen_id = v_order.kitchen_id;
  return v_addr;
end $$;

-- ---------------------------------------------------------------------------
-- Chat (one thread per order) and reviews
-- ---------------------------------------------------------------------------
create table public.messages (
  id          uuid primary key default gen_random_uuid(),
  order_id    uuid not null references public.orders (id) on delete cascade,
  sender_id   uuid not null default auth.uid() references public.profiles (id),
  body        text not null check (char_length(btrim(body)) between 1 and 1000),
  created_at  timestamptz not null default now()
);
create index messages_order_idx on public.messages (order_id, created_at);

create table public.reviews (
  order_id     uuid primary key references public.orders (id) on delete cascade,
  kitchen_id   uuid not null references public.kitchens (id) on delete cascade,
  customer_id  uuid not null references public.profiles (id),
  stars        smallint not null check (stars between 1 and 5),
  comment      text not null default '' check (char_length(comment) <= 500),
  created_at   timestamptz not null default now()
);
create index reviews_kitchen_idx on public.reviews (kitchen_id, created_at desc);

create or replace function public.submit_review(p_order_id uuid, p_stars smallint, p_comment text default '')
returns public.reviews
language plpgsql security definer set search_path = public, pg_temp
as $$
declare
  v_order public.orders;
  v_review public.reviews;
begin
  select * into v_order from public.orders where id = p_order_id;
  if not found or v_order.customer_id <> auth.uid() then
    raise exception 'LOKMA_FORBIDDEN' using errcode = '42501';
  end if;
  if v_order.status <> 'picked_up' then
    raise exception 'LOKMA_NOT_PICKED_UP';
  end if;

  insert into public.reviews (order_id, kitchen_id, customer_id, stars, comment)
  values (p_order_id, v_order.kitchen_id, auth.uid(), p_stars, left(coalesce(p_comment, ''), 500))
  on conflict (order_id) do update set stars = excluded.stars, comment = excluded.comment
  returning * into v_review;

  update public.kitchens k
     set rating_avg = s.avg, rating_count = s.cnt
    from (select round(avg(stars)::numeric, 2) as avg, count(*)::integer as cnt
            from public.reviews where kitchen_id = v_order.kitchen_id) s
   where k.id = v_order.kitchen_id;
  return v_review;
end $$;

-- ---------------------------------------------------------------------------
-- Admin
-- ---------------------------------------------------------------------------
create or replace function public.admin_set_kitchen_status(p_kitchen_id uuid, p_status public.kitchen_status)
returns public.kitchens
language plpgsql security definer set search_path = public, pg_temp
as $$
declare v_k public.kitchens;
begin
  if not public.is_admin() then
    raise exception 'LOKMA_FORBIDDEN' using errcode = '42501';
  end if;
  update public.kitchens set status = p_status where id = p_kitchen_id returning * into v_k;
  return v_k;
end $$;

-- ---------------------------------------------------------------------------
-- Row Level Security
-- ---------------------------------------------------------------------------
alter table public.profiles        enable row level security;
alter table public.kitchens        enable row level security;
alter table public.kitchen_private enable row level security;
alter table public.dishes          enable row level security;
alter table public.dish_days       enable row level security;
alter table public.orders          enable row level security;
alter table public.order_items     enable row level security;
alter table public.order_events    enable row level security;
alter table public.messages        enable row level security;
alter table public.reviews         enable row level security;

-- Start from zero privileges, then grant exactly what the app needs.
revoke all on all tables in schema public from anon, authenticated;
revoke all on all functions in schema public from public, anon, authenticated;

-- profiles: you see and edit only yourself (admins see everyone).
grant select on public.profiles to authenticated;
grant update (full_name, locale, town) on public.profiles to authenticated;
create policy profiles_select on public.profiles for select to authenticated
  using (id = auth.uid() or public.is_admin());
create policy profiles_update on public.profiles for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());

-- kitchens: approved kitchens are public; owners manage their own (not status/rating).
grant select on public.kitchens to anon, authenticated;
grant insert (owner_id, name, bio, town, approx_lat, approx_lng, delivers, delivery_fee_agorot, photo_path)
  on public.kitchens to authenticated;
grant update (name, bio, town, approx_lat, approx_lng, delivers, delivery_fee_agorot, photo_path)
  on public.kitchens to authenticated;
create policy kitchens_select on public.kitchens for select to anon, authenticated
  using (status = 'approved' or owner_id = auth.uid() or public.is_admin());
create policy kitchens_insert on public.kitchens for insert to authenticated
  with check (owner_id = auth.uid());
create policy kitchens_update on public.kitchens for update to authenticated
  using (owner_id = auth.uid()) with check (owner_id = auth.uid());

-- kitchen_private: owner and admin only.
grant select, insert, update on public.kitchen_private to authenticated;
create policy kitchen_private_all on public.kitchen_private for all to authenticated
  using (public.owns_kitchen(kitchen_id) or public.is_admin())
  with check (public.owns_kitchen(kitchen_id));

-- dishes: public when orderable; owners manage their own.
grant select on public.dishes to anon, authenticated;
grant insert (kitchen_id, name, description, ingredients, price_agorot, tags, allergens,
              allergens_confirmed_at, photo_path, is_active) on public.dishes to authenticated;
grant update (name, description, ingredients, price_agorot, tags, allergens,
              allergens_confirmed_at, photo_path, is_active) on public.dishes to authenticated;
grant delete on public.dishes to authenticated;
create policy dishes_select on public.dishes for select to anon, authenticated
  using (public.dish_is_public(id) or public.owns_kitchen(kitchen_id) or public.is_admin());
create policy dishes_insert on public.dishes for insert to authenticated
  with check (public.owns_kitchen(kitchen_id));
create policy dishes_update on public.dishes for update to authenticated
  using (public.owns_kitchen(kitchen_id)) with check (public.owns_kitchen(kitchen_id));
create policy dishes_delete on public.dishes for delete to authenticated
  using (public.owns_kitchen(kitchen_id));

-- dish_days: readable with the dish; written only through set_dish_day / place_order.
grant select on public.dish_days to anon, authenticated;
create policy dish_days_select on public.dish_days for select to anon, authenticated
  using (
    public.dish_is_public(dish_id)
    or exists (select 1 from public.dishes d where d.id = dish_id and public.owns_kitchen(d.kitchen_id))
    or public.is_admin()
  );

-- orders and their items/events: only the two parties (and admin). Writes via RPC only.
grant select on public.orders, public.order_items, public.order_events to authenticated;
create policy orders_select on public.orders for select to authenticated
  using (customer_id = auth.uid() or public.owns_kitchen(kitchen_id) or public.is_admin());
create policy order_items_select on public.order_items for select to authenticated
  using (public.is_order_party(order_id) or public.is_admin());
create policy order_events_select on public.order_events for select to authenticated
  using (public.is_order_party(order_id) or public.is_admin());

-- messages: the two parties of an order.
grant select, insert on public.messages to authenticated;
create policy messages_select on public.messages for select to authenticated
  using (public.is_order_party(order_id) or public.is_admin());
create policy messages_insert on public.messages for insert to authenticated
  with check (sender_id = auth.uid() and public.is_order_party(order_id));

-- reviews: public to read; written through submit_review.
grant select on public.reviews to anon, authenticated;
create policy reviews_select on public.reviews for select to anon, authenticated using (true);

-- RPCs callable by signed-in users only.
grant execute on function
  public.il_today(),
  public.is_admin(),
  public.set_dish_day(uuid, date, integer),
  public.place_order(uuid, date, public.fulfilment, jsonb, uuid, text, text),
  public.set_order_status(uuid, public.order_status),
  public.get_pickup_address(uuid),
  public.submit_review(uuid, smallint, text),
  public.admin_set_kitchen_status(uuid, public.kitchen_status)
to authenticated;
-- Helper functions used inside RLS policies must be executable by the querying role.
grant execute on function
  public.owns_kitchen(uuid), public.dish_is_public(uuid), public.is_order_party(uuid), public.is_admin()
to anon, authenticated;
grant execute on function public.il_today() to anon;
