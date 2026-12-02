-- Admin tools: only admins can use them; reports only by order parties; statements are correct.
\set ON_ERROR_STOP on
insert into auth.users (id) values
  ('00000000-0000-0000-0000-0000000000a1'),  -- admin
  ('00000000-0000-0000-0000-0000000000a2'),  -- cook
  ('00000000-0000-0000-0000-0000000000a3'),  -- customer
  ('00000000-0000-0000-0000-0000000000a4');  -- outsider
update public.profiles set is_admin = true where id = '00000000-0000-0000-0000-0000000000a1';

insert into public.kitchens (owner_id, name, town, status)
values ('00000000-0000-0000-0000-0000000000a2', 'Admin Test Kitchen', 'الناصرة', 'approved');
select test.set('akitchen', (select id::text from public.kitchens where name = 'Admin Test Kitchen'));

-- Three orders this month: one completed (100 NIS food + 10 delivery), one declined, one no-show.
insert into public.orders (customer_id, kitchen_id, for_day, fulfilment, delivery_address, status,
                           subtotal_agorot, delivery_fee_agorot, total_agorot, idempotency_key)
values ('00000000-0000-0000-0000-0000000000a3', test.get('akitchen')::uuid, public.il_today(), 'delivery', 'x', 'picked_up', 10000, 1000, 11000, gen_random_uuid());
select test.set('aorder', (select id::text from public.orders where kitchen_id = test.get('akitchen')::uuid limit 1));
insert into public.orders (customer_id, kitchen_id, for_day, fulfilment, status, subtotal_agorot, total_agorot, idempotency_key)
values ('00000000-0000-0000-0000-0000000000a3', test.get('akitchen')::uuid, public.il_today(), 'pickup', 'rejected', 4000, 4000, gen_random_uuid());
with o as (
  insert into public.orders (customer_id, kitchen_id, for_day, fulfilment, status, subtotal_agorot, total_agorot, idempotency_key)
  values ('00000000-0000-0000-0000-0000000000a3', test.get('akitchen')::uuid, public.il_today(), 'pickup', 'cancelled', 4000, 4000, gen_random_uuid())
  returning id)
insert into public.order_events (order_id, from_status, to_status) select id, 'ready', 'cancelled' from o;

set role authenticated;

-- Outsider and customer cannot use admin tools.
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000000a3', false);
select test.fails($$ select * from public.admin_overview() $$, '%LOKMA_FORBIDDEN%', 'customer cannot see admin overview');
select test.fails($$ select * from public.admin_monthly_statement(public.il_today()) $$, '%LOKMA_FORBIDDEN%', 'customer cannot see statements');

-- Customer reports a problem with their own order.
select test.set('areport', (public.submit_report(test.get('aorder')::uuid, 'food_quality', 'كان بارد')).id::text);
select test.ok((select count(*) from public.reports) = 1, 'reporter sees own report');
select test.fails($$ select public.admin_resolve_report(test.get('areport')::uuid, 'ok') $$, '%LOKMA_FORBIDDEN%', 'customer cannot resolve reports');

select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000000a4', false);
select test.fails($$ select public.submit_report(test.get('aorder')::uuid, 'other', 'spam') $$, '%LOKMA_FORBIDDEN%',
  'outsider cannot report someone else''s order');
select test.ok((select count(*) from public.reports) = 0, 'outsider cannot read reports');
select test.fails($$ insert into public.reports (reason) values ('other') $$, '%permission denied%', 'reports cannot be inserted directly');

-- Admin.
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000000a1', false);
select test.ok((select open_reports from public.admin_overview()) >= 1, 'admin overview counts open reports');
select public.admin_resolve_report(test.get('areport')::uuid, 'تواصلنا مع المطبخ');
select test.ok((select status from public.reports where id = test.get('areport')::uuid) = 'resolved', 'admin resolves report');

select test.ok((select completed_orders from public.admin_monthly_statement(public.il_today(), 1000)
                 where kitchen_id = test.get('akitchen')::uuid) = 1, 'statement counts completed orders only');
select test.ok((select gross_agorot from public.admin_monthly_statement(public.il_today(), 1000)
                 where kitchen_id = test.get('akitchen')::uuid) = 10000, 'gross is food subtotal (delivery fee excluded)');
select test.ok((select fee_agorot from public.admin_monthly_statement(public.il_today(), 1000)
                 where kitchen_id = test.get('akitchen')::uuid) = 1000, '10% fee = 10 NIS');
select test.ok((select fee_agorot from public.admin_monthly_statement(public.il_today(), 0)
                 where kitchen_id = test.get('akitchen')::uuid) = 0, 'beta rate 0% → no fee');
select test.ok((select declined from public.admin_monthly_statement(public.il_today())
                 where kitchen_id = test.get('akitchen')::uuid) = 1, 'declined orders counted');
select test.ok((select no_shows from public.admin_monthly_statement(public.il_today())
                 where kitchen_id = test.get('akitchen')::uuid) = 1, 'no-shows counted');
select test.fails($$ select * from public.admin_monthly_statement(public.il_today(), 5000) $$, '%LOKMA_BAD_INPUT%',
  'absurd fee rate rejected');
reset role;
