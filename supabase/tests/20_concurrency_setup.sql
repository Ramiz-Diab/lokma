-- Setup for the parallel overselling test: one approved kitchen, one dish with 5 portions, 30 buyers.
\set ON_ERROR_STOP on
insert into auth.users (id) values ('00000000-0000-0000-0000-0000000000cc');
insert into auth.users (id)
  select ('00000000-0000-0000-0000-0000000001' || lpad(g::text, 2, '0'))::uuid from generate_series(1, 30) g;

insert into public.kitchens (owner_id, name, town, status)
values ('00000000-0000-0000-0000-0000000000cc', 'Concurrency Kitchen', 'الناصرة', 'approved');
select test.set('ckitchen', (select id::text from public.kitchens where name = 'Concurrency Kitchen'));
insert into public.dishes (kitchen_id, name, price_agorot, allergens_confirmed_at)
values (test.get('ckitchen')::uuid, 'كبة', 4000, now());
select test.set('cdish', (select id::text from public.dishes where name = 'كبة'));
insert into public.dish_days (dish_id, day, portions_total, portions_left)
values (test.get('cdish')::uuid, public.il_today(), 5, 5);
