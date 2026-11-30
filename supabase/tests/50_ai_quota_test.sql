\set ON_ERROR_STOP on
insert into auth.users (id) values ('00000000-0000-0000-0000-0000000000f1');
set role authenticated;
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-0000000000f1', false);
select test.ok(public.ai_take_quota(2, 5), 'first AI call allowed');
select test.ok(public.ai_take_quota(2, 5), 'second AI call allowed');
select test.ok(not public.ai_take_quota(2, 5), 'third AI call blocked by the daily cap of 2');
select test.fails($$ select * from public.ai_usage $$, '%permission denied%', 'usage table is not readable by clients');
select test.ok((select count(*) from public.kitchen_sales_stats(28)) = 0, 'sales stats only cover your own kitchen');
reset role;
set role anon;
select set_config('request.jwt.claim.sub', '', false);
select test.ok(public.ai_take_quota(2, 1), 'guest bucket allows its first call');
select test.ok(not public.ai_take_quota(2, 1), 'guest bucket is capped globally');
reset role;
