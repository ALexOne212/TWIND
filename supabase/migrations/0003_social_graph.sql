-- TWIND social graph: explicit friendship requests and private blocks.
-- Apply after 0001_init.sql and 0002_admin.sql on the free project.

create table if not exists public.friend_requests (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references auth.users(id) on delete cascade,
  recipient_id uuid not null references auth.users(id) on delete cascade,
  status text not null default 'pending' check (status in ('pending', 'accepted', 'declined', 'cancelled')),
  created_at timestamptz not null default now(),
  responded_at timestamptz,
  check (sender_id <> recipient_id)
);

create unique index if not exists friend_requests_pending_pair_idx
  on public.friend_requests (sender_id, recipient_id) where status = 'pending';
create index if not exists friend_requests_recipient_idx
  on public.friend_requests (recipient_id, status, created_at desc);

create table if not exists public.user_blocks (
  blocker_id uuid not null references auth.users(id) on delete cascade,
  blocked_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  check (blocker_id <> blocked_id)
);

alter table public.friend_requests enable row level security;
alter table public.user_blocks enable row level security;

create policy friend_requests_select_participant on public.friend_requests
  for select to authenticated using (sender_id = auth.uid() or recipient_id = auth.uid());
create policy friend_requests_insert_sender on public.friend_requests
  for insert to authenticated with check (sender_id = auth.uid() and sender_id <> recipient_id);
create policy friend_requests_update_participant on public.friend_requests
  for update to authenticated
  using (sender_id = auth.uid() or recipient_id = auth.uid())
  with check (sender_id = auth.uid() or recipient_id = auth.uid());

create policy user_blocks_select_own on public.user_blocks
  for select to authenticated using (blocker_id = auth.uid());
create policy user_blocks_insert_own on public.user_blocks
  for insert to authenticated with check (blocker_id = auth.uid() and blocker_id <> blocked_id);
create policy user_blocks_delete_own on public.user_blocks
  for delete to authenticated using (blocker_id = auth.uid());

create or replace function public.are_friends(p_user uuid, p_other uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.friend_requests r where r.status = 'accepted'
      and ((r.sender_id = p_user and r.recipient_id = p_other)
        or (r.sender_id = p_other and r.recipient_id = p_user))
  );
$$;
revoke all on function public.are_friends(uuid, uuid) from public, anon;
grant execute on function public.are_friends(uuid, uuid) to authenticated;
