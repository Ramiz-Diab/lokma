-- Reviews are public, but who wrote them is not: hide customer_id from clients.
revoke select on public.reviews from anon, authenticated;
grant select (order_id, kitchen_id, stars, comment, created_at) on public.reviews to anon, authenticated;
