-- Public data must not leak who did what.
\set ON_ERROR_STOP on
set role anon;
select set_config('request.jwt.claim.sub', '', false);
select test.fails($$ select customer_id from public.reviews $$, '%permission denied%',
  'anonymous visitors cannot see who wrote a review');
select test.ok((select count(*) >= 0 from (select stars, comment from public.reviews) r), 'review text and stars stay public');
select test.fails($$ select address from public.kitchen_private $$, '%permission denied%',
  'anonymous visitors cannot read kitchen addresses');
select test.fails($$ select * from public.orders $$, '%permission denied%', 'anonymous visitors cannot read orders');
select test.fails($$ select * from public.messages $$, '%permission denied%', 'anonymous visitors cannot read chats');
reset role;
