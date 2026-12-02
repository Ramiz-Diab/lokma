-- The customer's own "what AI avoids for me" list. Private: profiles are readable
-- only by their owner (and admins), so cooks never see it.
alter table public.profiles
  add column if not exists avoid_allergens public.allergen[] not null default '{}';

grant update (avoid_allergens) on public.profiles to authenticated;
