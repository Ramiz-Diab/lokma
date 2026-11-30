-- Stale 'sent' orders from past days get cancelled and logged; others are untouched.
\set ON_ERROR_STOP on
insert into auth.users (id) values ('00000000-0000-0000-0000-0000000000e1'), ('00000000-0000-0000-0000-0000000000e2');
insert into public.kitchens (owner_id, name, town, status)
values ('00000000-0000-0000-0000-0000000000e1', 'Stale Kitchen', 'الناصرة', 'approved');
select test.set('skitchen', (select id::text from public.kitchens where name = 'Stale Kitchen'));

insert into public.orders (customer_id, kitchen_id, for_day, fulfilment, status, subtotal_agorot, total_agorot, idempotency_key)
values
  ('00000000-0000-0000-0000-0000000000e2', test.get('skitchen')::uuid, public.il_today() - 1, 'pickup', 'sent',      100, 100, gen_random_uuid()),
  ('00000000-0000-0000-0000-0000000000e2', test.get('skitchen')::uuid, public.il_today() - 1, 'pickup', 'picked_up', 100, 100, gen_random_uuid()),
  ('00000000-0000-0000-0000-0000000000e2', test.get('skitchen')::uuid, public.il_today(),     'pickup', 'sent',      100, 100, gen_random_uuid());

select test.ok(public.expire_stale_orders() = 1, 'exactly one stale order expired');
select test.ok((select count(*) from public.orders where kitchen_id = test.get('skitchen')::uuid and status = 'cancelled') = 1,
  'yesterday''s unanswered order is cancelled');
select test.ok((select count(*) from public.orders where kitchen_id = test.get('skitchen')::uuid and status = 'sent') = 1,
  'today''s order is untouched');
select test.ok((select count(*) from public.order_events e join public.orders o on o.id = e.order_id
                 where o.kitchen_id = test.get('skitchen')::uuid and e.to_status = 'cancelled' and e.actor_id is null) = 1,
  'auto-cancel is logged with no actor');

set role authenticated;
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000000e2', false);
select test.fails($$ select public.expire_stale_orders() $$, '%permission denied%', 'clients cannot run housekeeping');
reset role;
