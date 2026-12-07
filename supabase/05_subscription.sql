-- Readora: real subscriptions + protected premium files. Run once in SQL Editor.

-- 1) Who counts as premium?
--    * 'active'   -> premium until current_period_end (no end date = does not expire)
--    * 'canceled' -> the person stopped renewing but paid until current_period_end, so still premium
--    * 'expired'  -> not premium
create or replace function public.is_premium_user()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.subscriptions s
    where s.user_id = (select auth.uid())
      and s.status in ('active', 'canceled')
      and (
        s.current_period_end > now()
        or (s.status = 'active' and s.current_period_end is null)
      )
  );
$$;

-- 2) Private storage for premium EPUB files (nobody can open them with a public link)
insert into storage.buckets (id, name, public)
values ('epubs', 'epubs', false)
on conflict (id) do nothing;

-- Only signed-in people with an active subscription can get a link to these files.
drop policy if exists "epubs: active subscribers can read" on storage.objects;
create policy "epubs: active subscribers can read" on storage.objects
  for select to authenticated
  using (bucket_id = 'epubs' and (select public.is_premium_user()));

-- ---------------------------------------------------------------------------
-- TESTING (copy one block at a time, put YOUR email in, press Run).
-- Real payments will write this table from a server function; the app itself can
-- never write to it.
--
-- Give yourself 30 days of premium:
--   insert into public.subscriptions (user_id, plan, status, current_period_end, source)
--   select id, 'monthly', 'active', now() + interval '30 days', 'manual'
--   from auth.users where email = 'YOUR@EMAIL.com'
--   on conflict (user_id) do update set
--     plan = excluded.plan, status = excluded.status,
--     current_period_end = excluded.current_period_end, source = excluded.source,
--     updated_at = now();
--
-- Take it away again:
--   update public.subscriptions set status = 'expired', updated_at = now()
--   where user_id = (select id from auth.users where email = 'YOUR@EMAIL.com');
--
-- Point a premium book at a file you uploaded to Storage -> epubs (example: gut345):
--   update public.book_files set epub_path = 'dracula.epub', epub_url = null
--   where book_id = 'gut345';
-- ---------------------------------------------------------------------------
