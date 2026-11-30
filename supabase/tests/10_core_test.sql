-- Invariant tests for the core schema. Run with ON_ERROR_STOP; any failed assert aborts.
\set ON_ERROR_STOP on
\set QUIET on

create schema test;
grant usage on schema test to anon, authenticated;

create function test.ok(cond boolean, msg text) returns void language plpgsql as $$
begin
  if cond is not true then raise exception 'ASSERT FAILED: %', msg; end if;
  raise notice 'ok - %', msg;
end $$;

create function test.fails(stmt text, pattern text, msg text) returns void language plpgsql as $$
begin
  execute stmt;
  raise exception 'ASSERT FAILED (no error): %', msg;
exception when others then
  if sqlerrm like 'ASSERT FAILED%' then raise; end if;
  if sqlerrm not like pattern then
    raise exception 'ASSERT FAILED: % (got "%")', msg, sqlerrm;
  end if;
  raise notice 'ok - %', msg;
end $$;
grant execute on all functions in schema test to anon, authenticated;

-- Shared scratch values across role switches.
create table test.vars (k text primary key, v text);
grant all on test.vars to anon, authenticated;
create function test.set(k text, v text) returns void language sql as
  $$ insert into test.vars values (k, v) on conflict (k) do update set v = excluded.v $$;
create function test.get(k text) returns text language sql stable as
  $$ select v from test.vars where vars.k = get.k $$;
grant execute on all functions in schema test to anon, authenticated;

-- Users: admin, cook, second cook, two customers.
insert into auth.users (id) values
  ('00000000-0000-0000-0000-00000000000a'),
  ('00000000-0000-0000-0000-00000000000c'),
  ('00000000-0000-0000-0000-00000000000d'),
  ('00000000-0000-0000-0000-000000000001'),
  ('00000000-0000-0000-0000-000000000002');
select test.ok((select count(*) from public.profiles) = 5, 'profile auto-created for each auth user');
update public.profiles set is_admin = true where id = '00000000-0000-0000-0000-00000000000a';
update public.profiles set full_name = 'Layla' where id = '00000000-0000-0000-0000-000000000001';

-- ===== Cook sets up a kitchen =====
set role authenticated;
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-00000000000c', false);

insert into public.kitchens (owner_id, name, town, delivers, delivery_fee_agorot)
values ('00000000-0000-0000-0000-00000000000c', 'مطبخ أم سليم', 'الناصرة', true, 1000);
select test.set('kitchen', (select id::text from public.kitchens));
insert into public.kitchen_private (kitchen_id, address)
values (test.get('kitchen')::uuid, 'شارع 6071، بيت 12');

insert into public.dishes (kitchen_id, name, price_agorot, ingredients, allergens, allergens_confirmed_at)
values (test.get('kitchen')::uuid, 'مقلوبة', 4500, 'رز، جاج، لوز', '{tree_nuts}', now());
select test.set('dish', (select id::text from public.dishes));
select public.set_dish_day(test.get('dish')::uuid, public.il_today(), 3);

select test.ok((select status from public.kitchens) = 'pending', 'new kitchen starts pending');
select test.fails(
  $$ update public.kitchens set status = 'approved' $$,
  '%permission denied%', 'cook cannot approve own kitchen');
select test.fails(
  $$ update public.kitchens set rating_avg = 5 $$,
  '%permission denied%', 'cook cannot set own rating');
select test.fails(
  format($$ select public.place_order(%L, public.il_today(), 'pickup', '[{"dish_id":"%s","qty":1}]', gen_random_uuid()) $$,
         test.get('kitchen'), test.get('dish')),
  '%LOKMA_KITCHEN_UNAVAILABLE%', 'cannot order from a pending kitchen');

-- ===== Customer cannot see a pending kitchen =====
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000001', false);
select test.ok((select count(*) from public.kitchens) = 0, 'pending kitchen hidden from customers');

-- ===== Admin approves =====
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-00000000000a', false);
select public.admin_set_kitchen_status(test.get('kitchen')::uuid, 'approved');

select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000001', false);
select test.fails($$ select public.admin_set_kitchen_status(test.get('kitchen')::uuid, 'suspended') $$,
  '%LOKMA_FORBIDDEN%', 'customer cannot use admin RPC');
select test.ok((select count(*) from public.kitchens) = 1, 'approved kitchen visible');
select test.ok((select count(*) from public.dishes) = 1, 'confirmed dish visible');
select test.ok((select count(*) from public.kitchen_private) = 0, 'exact address hidden from customers');
select test.ok((select count(*) from public.profiles) = 1, 'customer sees only own profile');

-- ===== Ordering, idempotency, overselling =====
select test.set('key1', gen_random_uuid()::text);
select test.set('order1', (public.place_order(
  test.get('kitchen')::uuid, public.il_today(), 'pickup',
  jsonb_build_array(jsonb_build_object('dish_id', test.get('dish'), 'qty', 2)),
  test.get('key1')::uuid)).id::text);
select test.ok((select portions_left from public.dish_days) = 1, 'portions decremented 3 -> 1');
select test.ok((select total_agorot from public.orders where id = test.get('order1')::uuid) = 9000,
  'total computed on the server (2 x 45 NIS)');
select test.ok((select customer_name from public.orders where id = test.get('order1')::uuid) = 'Layla',
  'customer name snapshotted on order');

select test.ok((public.place_order(
  test.get('kitchen')::uuid, public.il_today(), 'pickup',
  jsonb_build_array(jsonb_build_object('dish_id', test.get('dish'), 'qty', 2)),
  test.get('key1')::uuid)).id::text = test.get('order1'), 'retry with same key returns same order');
select test.ok((select portions_left from public.dish_days) = 1, 'retry did not decrement again');

select test.fails(
  format($$ select public.place_order(%L, public.il_today(), 'delivery', '[{"dish_id":"%s","qty":1}]', gen_random_uuid()) $$,
         test.get('kitchen'), test.get('dish')),
  '%LOKMA_ADDRESS_REQUIRED%', 'delivery needs an address');
select test.fails(
  format($$ select public.place_order(%L, public.il_today() + 8, 'pickup', '[{"dish_id":"%s","qty":1}]', gen_random_uuid()) $$,
         test.get('kitchen'), test.get('dish')),
  '%LOKMA_BAD_DAY%', 'cannot order more than 7 days ahead');
select test.fails(
  format($$ select public.place_order(%L, public.il_today() + 1, 'pickup', '[{"dish_id":"%s","qty":1}]', gen_random_uuid()) $$,
         test.get('kitchen'), test.get('dish')),
  '%LOKMA_SOLD_OUT%', 'no portions published for tomorrow = sold out');
select test.fails(
  $$ insert into public.orders (customer_id, kitchen_id, for_day, fulfilment, subtotal_agorot, total_agorot, idempotency_key)
     values (auth.uid(), test.get('kitchen')::uuid, public.il_today(), 'pickup', 0, 0, gen_random_uuid()) $$,
  '%permission denied%', 'orders cannot be inserted directly (must use place_order)');
select test.fails(
  $$ update public.dish_days set portions_left = 99 $$,
  '%permission denied%', 'customer cannot edit portions');
select test.ok(public.get_pickup_address(test.get('order1')::uuid) is null,
  'address hidden while order is only sent');

select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000002', false);
select test.fails(
  format($$ select public.place_order(%L, public.il_today(), 'pickup', '[{"dish_id":"%s","qty":2}]', gen_random_uuid()) $$,
         test.get('kitchen'), test.get('dish')),
  '%LOKMA_SOLD_OUT%', 'second customer cannot buy more than what is left');
select test.ok((select count(*) from public.orders) = 0, 'other customer cannot see the order');
select test.fails(
  format($$ insert into public.messages (order_id, body) values (%L, 'hi') $$, test.get('order1')),
  '%row-level security%', 'outsider cannot write into the order chat');

-- ===== Cook accepts; address revealed; chat works =====
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-00000000000c', false);
select test.fails(
  format($$ select public.place_order(%L, public.il_today(), 'pickup', '[{"dish_id":"%s","qty":1}]', gen_random_uuid()) $$,
         test.get('kitchen'), test.get('dish')),
  '%LOKMA_OWN_KITCHEN%', 'cook cannot order from own kitchen');
select public.set_order_status(test.get('order1')::uuid, 'accepted');

select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000001', false);
select test.ok(public.get_pickup_address(test.get('order1')::uuid) = 'شارع 6071، بيت 12',
  'address revealed to customer after acceptance');
insert into public.messages (order_id, body) values (test.get('order1')::uuid, 'متى بكون جاهز؟');
select test.fails(
  format($$ select public.set_order_status(%L, 'cancelled') $$, test.get('order1')),
  '%LOKMA_BAD_TRANSITION%', 'customer cannot cancel after the kitchen accepted');

select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-00000000000c', false);
select test.ok((select count(*) from public.messages) = 1, 'cook reads the customer message');
select test.fails(
  format($$ select public.set_order_status(%L, 'picked_up') $$, test.get('order1')),
  '%LOKMA_BAD_TRANSITION%', 'cannot skip from accepted to picked_up');
select test.fails(
  format($$ select public.set_dish_day(%L, public.il_today(), 1) $$, test.get('dish')),
  '%LOKMA_BELOW_SOLD%', 'cook cannot set portions below what is already sold');
select public.set_order_status(test.get('order1')::uuid, 'cancelled');
select test.ok((select portions_left from public.dish_days) = 3, 'cancelled order returns portions to the menu');
select test.ok((select count(*) from public.order_events where order_id = test.get('order1')::uuid) = 3,
  'every status change is logged (sent, accepted, cancelled)');

-- ===== Allergen guard =====
update public.dishes set allergens = '{tree_nuts,dairy}' where id = test.get('dish')::uuid;
select test.ok((select allergens_confirmed_at from public.dishes) is null,
  'changing allergens without re-confirming clears the confirmation');
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000002', false);
select test.ok((select count(*) from public.dishes) = 0, 'unconfirmed dish disappears from the menu');
select test.fails(
  format($$ select public.place_order(%L, public.il_today(), 'pickup', '[{"dish_id":"%s","qty":1}]', gen_random_uuid()) $$,
         test.get('kitchen'), test.get('dish')),
  '%LOKMA_DISH_UNAVAILABLE%', 'unconfirmed dish cannot be ordered');
select test.fails(
  format($$ select public.set_dish_day(%L, public.il_today(), 50) $$, test.get('dish')),
  '%LOKMA_FORBIDDEN%', 'customer cannot set portions of someone else''s dish');
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-00000000000c', false);
update public.dishes set allergens_confirmed_at = now() where id = test.get('dish')::uuid;

-- ===== Full lifecycle + review =====
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000001', false);
select test.set('order2', (public.place_order(
  test.get('kitchen')::uuid, public.il_today(), 'delivery',
  jsonb_build_array(jsonb_build_object('dish_id', test.get('dish'), 'qty', 1)),
  gen_random_uuid(), 'بدون بصل', 'حي الصفافرة')).id::text);
select test.ok((select total_agorot from public.orders where id = test.get('order2')::uuid) = 5500,
  'delivery fee added to total (45 + 10)');
select test.fails(
  format($$ select public.submit_review(%L, 5::smallint, 'yum') $$, test.get('order2')),
  '%LOKMA_NOT_PICKED_UP%', 'cannot review before pickup');

select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-00000000000c', false);
select public.set_order_status(test.get('order2')::uuid, 'accepted');
select public.set_order_status(test.get('order2')::uuid, 'ready');
select public.set_order_status(test.get('order2')::uuid, 'picked_up');

select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000001', false);
select public.submit_review(test.get('order2')::uuid, 4::smallint, 'طيب كتير');
select test.ok((select rating_avg from public.kitchens) = 4.00 and (select rating_count from public.kitchens) = 1,
  'review updates kitchen rating');

-- ===== Anonymous browsing =====
reset role;
set role anon;
select set_config('request.jwt.claim.sub', '', false);
select test.ok((select count(*) from public.dishes) = 1, 'anonymous visitor can browse the public menu');
select test.fails(
  format($$ select public.place_order(%L, public.il_today(), 'pickup', '[{"dish_id":"%s","qty":1}]', gen_random_uuid()) $$,
         test.get('kitchen'), test.get('dish')),
  '%permission denied%', 'anonymous visitor cannot order');

reset role;
\echo 'ALL CORE TESTS PASSED'
