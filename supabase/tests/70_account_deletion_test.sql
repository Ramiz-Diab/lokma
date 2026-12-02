-- Account deletion: blocked with open orders; afterwards personal data is gone,
-- order records remain (detached), and the kitchen is closed.
\set ON_ERROR_STOP on
insert into auth.users (id) values
  ('00000000-0000-0000-0000-0000000000d1'),  -- cook who will delete
  ('00000000-0000-0000-0000-0000000000d2');  -- customer who will delete
update public.profiles set full_name = 'سلوى', town = 'الناصرة' where id = '00000000-0000-0000-0000-0000000000d2';

insert into public.kitchens (owner_id, name, town, status)
values ('00000000-0000-0000-0000-0000000000d1', 'Delete Me Kitchen', 'الرينة', 'approved');
select test.set('dkitchen', (select id::text from public.kitchens where name = 'Delete Me Kitchen'));
insert into public.kitchen_private (kitchen_id, address) values (test.get('dkitchen')::uuid, 'بيت سرّي');
insert into public.dishes (kitchen_id, name, price_agorot, allergens_confirmed_at)
values (test.get('dkitchen')::uuid, 'طبق', 3000, now());

insert into public.orders (customer_id, customer_name, kitchen_id, for_day, fulfilment, delivery_address, status,
                           subtotal_agorot, total_agorot, idempotency_key)
values ('00000000-0000-0000-0000-0000000000d2', 'سلوى', test.get('dkitchen')::uuid, public.il_today(), 'delivery',
        'شارع البشارة 5', 'accepted', 3000, 3000, gen_random_uuid());
select test.set('dorder', (select id::text from public.orders where kitchen_id = test.get('dkitchen')::uuid));
insert into public.messages (order_id, sender_id, body)
values (test.get('dorder')::uuid, '00000000-0000-0000-0000-0000000000d2', 'رقمي 050...');

set role authenticated;
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000000d2', false);
select test.fails($$ select public.prepare_account_deletion() $$, '%LOKMA_OPEN_ORDERS%',
  'cannot delete the account while an order is in progress');
reset role;
update public.orders set status = 'picked_up' where id = test.get('dorder')::uuid;

-- Customer deletes.
set role authenticated;
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000000d2', false);
select public.prepare_account_deletion();
reset role;
delete from auth.users where id = '00000000-0000-0000-0000-0000000000d2';  -- what the Edge Function does
select test.ok((select count(*) from public.profiles where id = '00000000-0000-0000-0000-0000000000d2') = 0, 'customer profile deleted');
select test.ok((select customer_id is null and customer_name = '' and delivery_address = '—'
                  from public.orders where id = test.get('dorder')::uuid), 'order kept but detached and anonymised');
select test.ok((select body = '—' and sender_id is null from public.messages where order_id = test.get('dorder')::uuid),
  'chat text erased');

-- Cook deletes.
set role authenticated;
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000000d1', false);
select public.prepare_account_deletion();
reset role;
delete from auth.users where id = '00000000-0000-0000-0000-0000000000d1';
select test.ok((select status = 'suspended' and owner_id is null and name = 'مطبخ محذوف'
                  from public.kitchens where id = test.get('dkitchen')::uuid), 'kitchen closed and detached');
select test.ok((select count(*) from public.kitchen_private where kitchen_id = test.get('dkitchen')::uuid) = 0,
  'kitchen address erased');
select test.ok((select bool_and(not is_active) from public.dishes where kitchen_id = test.get('dkitchen')::uuid),
  'dishes hidden');
select test.ok((select count(*) from public.orders where id = test.get('dorder')::uuid) = 1, 'order record still exists');

-- A raw delete (e.g. from the dashboard, skipping the app flow) still closes the kitchen.
insert into auth.users (id) values ('00000000-0000-0000-0000-0000000000d3');
insert into public.kitchens (owner_id, name, town, status)
values ('00000000-0000-0000-0000-0000000000d3', 'Raw Delete Kitchen', 'الناصرة', 'approved');
delete from auth.users where id = '00000000-0000-0000-0000-0000000000d3';
select test.ok((select status = 'suspended' from public.kitchens where name = 'Raw Delete Kitchen'),
  'ownerless kitchen is closed automatically');
