-- The "what AI avoids for me" list is health data: only its owner may read or change it.
\set ON_ERROR_STOP on
insert into auth.users (id) values
  ('00000000-0000-0000-0000-0000000000b1'),  -- customer
  ('00000000-0000-0000-0000-0000000000b2');  -- someone else (e.g. a cook)

set role authenticated;
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000000b1', false);
update public.profiles set avoid_allergens = '{tree_nuts,dairy}' where id = auth.uid();
select test.ok((select avoid_allergens = '{tree_nuts,dairy}'::public.allergen[] from public.profiles where id = auth.uid()),
  'a customer can save their own avoid list');
select test.fails($$ update public.profiles set avoid_allergens = '{rocks}' where id = auth.uid() $$,
  '%invalid input value%', 'only known allergens can be saved');

select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000000b2', false);
select test.ok((select count(*) from public.profiles where id = '00000000-0000-0000-0000-0000000000b1') = 0,
  'another user cannot read the avoid list');
update public.profiles set avoid_allergens = '{}' where id = '00000000-0000-0000-0000-0000000000b1';
reset role;
select test.ok((select avoid_allergens = '{tree_nuts,dairy}'::public.allergen[] from public.profiles
                where id = '00000000-0000-0000-0000-0000000000b1'), 'another user cannot change it');
