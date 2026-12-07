-- Readora step B2: account deletion. Run in SQL Editor (New query -> paste -> Run).
-- The app calls this from Profile -> Delete account. It deletes the signed-in
-- person's login; every row of theirs (profile, progress, bookmarks, notes,
-- wishlist, reviews, reading days, subscription) is removed with it, because those
-- tables use "on delete cascade". Google Play requires account deletion.

create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null then
    raise exception 'Not signed in';
  end if;
  delete from auth.users where id = (select auth.uid());
end;
$$;

-- only signed-in people may call it (never anonymous visitors)
revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
