-- Readora database (Supabase / Postgres). Run ONCE in: Supabase -> SQL Editor -> New query.
-- Safety rule used everywhere: Row Level Security (RLS) is ON, and a person can only
-- read or change their own rows. Nothing here needs the secret key.

-- ------------------------------------------------------------------ profiles
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text,
  language text not null default 'bn' check (language in ('bn', 'en')),
  daily_goal_min int not null default 10 check (daily_goal_min between 1 and 240),
  created_at timestamptz not null default now()
);

-- ------------------------------------------------------------------- catalog
create table public.books (
  id text primary key,
  title text not null,
  author text not null,
  language text not null default 'en' check (language in ('bn', 'en')),
  category text not null,
  description text not null default '',
  cover_url text,
  is_premium boolean not null default false,
  published boolean not null default true,
  source text not null default 'gutenberg' check (source in ('gutenberg', 'licensed', 'original')),
  sort_order int not null default 0,
  created_at timestamptz not null default now()
);

-- The file locations live in their own table so premium files stay protected.
create table public.book_files (
  book_id text primary key references public.books (id) on delete cascade,
  epub_url text,   -- external file (Gutenberg for now)
  epub_path text   -- path inside the private 'epubs' Storage bucket (step B4)
);

-- ------------------------------------------------------------- subscriptions
-- Written only by the server (payment webhooks / Edge Functions), never by the app.
create table public.subscriptions (
  user_id uuid primary key references auth.users (id) on delete cascade,
  plan text not null,
  status text not null check (status in ('active', 'canceled', 'expired')),
  current_period_end timestamptz,
  source text not null default 'demo',   -- demo | play | bkash | nagad
  updated_at timestamptz not null default now()
);

-- ----------------------------------------------------------- reading (per user)
create table public.reading_progress (
  user_id uuid not null references auth.users (id) on delete cascade,
  book_id text not null references public.books (id) on delete cascade,
  page int not null default 0,
  total int not null default 0,
  finished boolean not null default false,
  updated_at timestamptz not null default now(),
  primary key (user_id, book_id)
);

create table public.bookmarks (
  user_id uuid not null references auth.users (id) on delete cascade,
  book_id text not null references public.books (id) on delete cascade,
  page int not null,
  created_at timestamptz not null default now(),
  primary key (user_id, book_id, page)
);

create table public.highlights (
  user_id uuid not null references auth.users (id) on delete cascade,
  book_id text not null references public.books (id) on delete cascade,
  page int not null,
  block int not null,
  highlight boolean not null default false,
  note text not null default '',
  updated_at timestamptz not null default now(),
  primary key (user_id, book_id, page, block)
);

create table public.wishlist (
  user_id uuid not null references auth.users (id) on delete cascade,
  book_id text not null references public.books (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, book_id)
);

create table public.reviews (
  user_id uuid not null references auth.users (id) on delete cascade,
  book_id text not null references public.books (id) on delete cascade,
  stars int not null check (stars between 1 and 5),
  body text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (user_id, book_id)
);
create index reviews_book_idx on public.reviews (book_id);

create table public.reading_days (
  user_id uuid not null references auth.users (id) on delete cascade,
  day date not null,
  seconds int not null default 0 check (seconds >= 0),
  primary key (user_id, day)
);

-- ------------------------------------------------------------------ helpers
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
      and s.status = 'active'
      and (s.current_period_end is null or s.current_period_end > now())
  );
$$;

-- Every new sign-up gets a profile row automatically.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'display_name', split_part(new.email, '@', 1)));
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ------------------------------------------------------- Row Level Security
alter table public.profiles enable row level security;
alter table public.books enable row level security;
alter table public.book_files enable row level security;
alter table public.subscriptions enable row level security;
alter table public.reading_progress enable row level security;
alter table public.bookmarks enable row level security;
alter table public.highlights enable row level security;
alter table public.wishlist enable row level security;
alter table public.reviews enable row level security;
alter table public.reading_days enable row level security;

-- profiles: read and edit only your own
create policy "profiles: read own" on public.profiles
  for select to authenticated using ((select auth.uid()) = id);
create policy "profiles: update own" on public.profiles
  for update to authenticated
  using ((select auth.uid()) = id) with check ((select auth.uid()) = id);

-- books: everyone can browse the published catalog (no file links in this table)
create policy "books: browse published" on public.books
  for select to anon, authenticated using (published);

-- book_files: free books for everyone, premium books only for active subscribers
create policy "book_files: free or subscriber" on public.book_files
  for select to anon, authenticated
  using (
    exists (
      select 1 from public.books b
      where b.id = book_files.book_id and b.published
        and (not b.is_premium or (select public.is_premium_user()))
    )
  );

-- subscriptions: you can read your own; nobody can write from the app
create policy "subscriptions: read own" on public.subscriptions
  for select to authenticated using ((select auth.uid()) = user_id);

-- your own reading data
create policy "progress: own" on public.reading_progress
  for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "bookmarks: own" on public.bookmarks
  for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "highlights: own" on public.highlights
  for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "wishlist: own" on public.wishlist
  for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "reading_days: own" on public.reading_days
  for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

-- reviews: signed-in readers can read all reviews, but only write their own
create policy "reviews: read all" on public.reviews
  for select to authenticated using (true);
create policy "reviews: write own" on public.reviews
  for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
