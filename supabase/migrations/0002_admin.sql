-- =============================================================================
-- RIDEON · 0002_admin.sql
-- Server-side admin/moderation layer for the RIDEON web admin panel (admin/).
--
-- STATUS: draft, not applied to a live Supabase project yet.
-- Apply AFTER 0001_init.sql:
--   supabase db push          (or paste into Dashboard → SQL Editor)
--
-- Security model
--   * Staff are listed in `admin_users` (role: 'admin' | 'moderator').
--     Rows can only be added/removed from the SQL Editor / service role.
--   * Every admin_* RPC re-checks `is_staff()` (or `is_admin()` for sensitive
--     operations) on the server. The web panel uses only the public anon key
--     plus the signed-in staff member's JWT — never the service_role key.
--   * All staff actions are written to `admin_audit_log`.
--   * Blocking a rider sets `profiles.is_blocked`; blocking yourself is denied.
--   * XP changes are participation-only and logged with the previous value.
--   * No function here ever exposes passwords, tokens, home coordinates or
--     exact live locations. The panel sees e-mail addresses only for staff.
--
-- Bootstrap the first admin (run once in the SQL Editor after creating the
-- user in Authentication → Users):
--
--   insert into public.admin_users (user_id, role)
--   select id, 'admin' from auth.users where email = 'owner@example.com'
--   on conflict (user_id) do update set role = 'admin';
-- =============================================================================

-- ---------------------------------------------------------------------------
-- Staff & audit tables
-- ---------------------------------------------------------------------------
create table if not exists public.admin_users (
  user_id    uuid primary key references auth.users (id) on delete cascade,
  role       text not null default 'moderator' check (role in ('admin', 'moderator')),
  created_at timestamptz not null default now()
);

alter table public.admin_users enable row level security;

create table if not exists public.admin_audit_log (
  id          uuid primary key default gen_random_uuid(),
  actor_id    uuid references auth.users (id) on delete set null,
  actor_name  text not null default '',
  action      text not null,
  target_type text not null default '',
  target_id   text not null default '',
  details     text not null default '',
  created_at  timestamptz not null default now()
);

create index if not exists admin_audit_created_idx
  on public.admin_audit_log (created_at desc);

alter table public.admin_audit_log enable row level security;

-- Blocked flag on profiles (honoured by the mobile client in Phase 2).
alter table public.profiles add column if not exists is_blocked boolean not null default false;
alter table public.profiles add column if not exists blocked_reason text not null default '';
alter table public.profiles add column if not exists blocked_at timestamptz;

-- Tighten grants: staff tables are read-only for API roles, all writes go
-- through the SECURITY DEFINER functions below or the SQL Editor.
revoke all on public.admin_users from public, anon, authenticated;
grant select on public.admin_users to authenticated;
revoke all on public.admin_audit_log from public, anon, authenticated;
grant select on public.admin_audit_log to authenticated;

-- ---------------------------------------------------------------------------
-- Role helpers
-- ---------------------------------------------------------------------------
create or replace function public.is_staff()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.admin_users a where a.user_id = auth.uid()
  );
$$;

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.admin_users a
     where a.user_id = auth.uid() and a.role = 'admin'
  );
$$;

drop policy if exists admin_users_select_staff on public.admin_users;
create policy admin_users_select_staff on public.admin_users
  for select to authenticated using (user_id = auth.uid() or public.is_admin());

drop policy if exists admin_audit_select_staff on public.admin_audit_log;
create policy admin_audit_select_staff on public.admin_audit_log
  for select to authenticated using (public.is_staff());

-- Internal audit writer. Not callable by API roles directly.
create or replace function public._admin_log(
  p_action text,
  p_target_type text,
  p_target_id text,
  p_details text default ''
) returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_name text;
begin
  if not public.is_staff() then
    raise exception 'STAFF_REQUIRED' using errcode = '42501';
  end if;
  select coalesce(nullif(p.name, ''), p.username, 'staff')
    into v_name
    from public.profiles p
   where p.user_id = v_uid;
  insert into public.admin_audit_log
    (actor_id, actor_name, action, target_type, target_id, details)
  values
    (v_uid, coalesce(v_name, 'staff'), p_action,
     coalesce(p_target_type, ''), coalesce(p_target_id, ''), coalesce(p_details, ''));
end;
$$;

-- ---------------------------------------------------------------------------
-- admin_me(): identifies the signed-in staff member for the panel
-- ---------------------------------------------------------------------------
create or replace function public.admin_me()
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select case
    when a.user_id is null then null
    else jsonb_build_object(
      'user_id', a.user_id,
      'role', a.role,
      'name', coalesce(nullif(p.name, ''), p.username, ''),
      'username', coalesce(p.username, ''),
      'email', coalesce(u.email, '')
    )
  end
  from public.admin_users a
  left join public.profiles p on p.user_id = a.user_id
  left join auth.users u on u.id = a.user_id
  where a.user_id = auth.uid();
$$;

-- ---------------------------------------------------------------------------
-- admin_stats(): counters for the dashboard
-- ---------------------------------------------------------------------------
create or replace function public.admin_stats()
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not public.is_staff() then
    raise exception 'STAFF_REQUIRED' using errcode = '42501';
  end if;
  return jsonb_build_object(
    'riders',          (select count(*) from public.profiles),
    'blocked',         (select count(*) from public.profiles where is_blocked),
    'staff',           (select count(*) from public.admin_users),
    'posts',           (select count(*) from public.posts),
    'comments',        (select count(*) from public.comments),
    'trips',           (select count(*) from public.trips),
    'clubs',           (select count(*) from public.clubs),
    'places',          (select count(*) from public.places),
    'meets',           (select count(*) from public.meets),
    'routes',          (select count(*) from public.routes),
    'quests',          (select count(*) from public.quests),
    'bikes',           (select count(*) from public.bikes),
    'messages',        (select count(*) from public.messages),
    'voice_rooms',     (select count(*) from public.voice_rooms),
    'help_open',       (select count(*) from public.help_requests where status in ('open', 'onway')),
    'reports_pending', (select count(*) from public.reports where status in ('pending', 'reviewing')),
    'reports_total',   (select count(*) from public.reports)
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- Reports queue
-- ---------------------------------------------------------------------------
create or replace function public.admin_list_reports(
  p_status text default null,
  p_limit integer default 100
) returns table (
  id             uuid,
  reporter_id    uuid,
  reporter_name  text,
  target_type    text,
  target_id      text,
  reason         text,
  comment        text,
  status         text,
  created_at     timestamptz,
  reviewed_at    timestamptz,
  target_preview text,
  target_author  text
)
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not public.is_staff() then
    raise exception 'STAFF_REQUIRED' using errcode = '42501';
  end if;

  return query
  select
    r.id,
    r.reporter_id,
    coalesce(nullif(rp.name, ''), rp.username, 'Райдер') as reporter_name,
    r.target_type,
    r.target_id,
    r.reason,
    r.comment,
    r.status,
    r.created_at,
    r.reviewed_at,
    case r.target_type
      when 'post' then
        (select left(coalesce(p.text, p.place_name, 'Пост'), 180)
           from public.posts p where p.id::text = r.target_id)
      when 'comment' then
        (select left(c.text, 180)
           from public.comments c where c.id::text = r.target_id)
      when 'rider' then
        (select coalesce(nullif(pr.name, ''), pr.username, 'Райдер') || ' · @' || pr.username
           from public.profiles pr where pr.user_id::text = r.target_id)
      when 'club' then
        (select c.name from public.clubs c where c.id::text = r.target_id)
      when 'place' then
        (select pl.name from public.places pl where pl.id::text = r.target_id)
      when 'route' then
        (select rt.title from public.routes rt where rt.id::text = r.target_id)
      when 'help' then
        (select h.title from public.help_requests h where h.id::text = r.target_id)
      else null
    end as target_preview,
    case r.target_type
      when 'post' then
        (select coalesce(pa.name, pa.username, '')
           from public.posts p join public.profiles pa on pa.user_id = p.author_id
          where p.id::text = r.target_id)
      when 'comment' then
        (select coalesce(ca.name, ca.username, '')
           from public.comments c join public.profiles ca on ca.user_id = c.author_id
          where c.id::text = r.target_id)
      else null
    end as target_author
  from public.reports r
  left join public.profiles rp on rp.user_id = r.reporter_id
  where coalesce(p_status, 'all') = 'all'
     or r.status = p_status
  order by
    case r.status when 'pending' then 0 when 'reviewing' then 1 else 2 end,
    r.created_at desc
  limit least(greatest(coalesce(p_limit, 100), 1), 500);
end;
$$;

-- Move a report through moderation. For 'actioned' the offending post or
-- comment is removed; other target types are only marked as handled here.
create or replace function public.admin_resolve_report(
  p_report_id uuid,
  p_action text,
  p_note text default ''
) returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_report public.reports%rowtype;
  v_removed integer := 0;
  v_removed_kind text := '';
  v_uuid_re constant text := '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$';
begin
  if not public.is_staff() then
    raise exception 'STAFF_REQUIRED' using errcode = '42501';
  end if;
  if p_action not in ('actioned', 'rejected', 'reviewing', 'pending') then
    raise exception 'INVALID_ACTION' using errcode = '22023';
  end if;

  select * into v_report from public.reports where id = p_report_id for update;
  if not found then
    raise exception 'REPORT_NOT_FOUND' using errcode = 'P0002';
  end if;

  if p_action = 'actioned'
     and v_report.target_type in ('post', 'comment')
     and v_report.target_id ~ v_uuid_re then
    if v_report.target_type = 'post' then
      delete from public.posts where id = v_report.target_id::uuid;
      get diagnostics v_removed = row_count;
    else
      delete from public.comments where id = v_report.target_id::uuid;
      get diagnostics v_removed = row_count;
    end if;
    v_removed_kind = v_report.target_type;
  end if;

  update public.reports
     set status = p_action,
         reviewed_at = case when p_action in ('actioned', 'rejected') then now() else null end
   where id = p_report_id;

  perform public._admin_log(
    'report_' || p_action,
    'report',
    p_report_id::text,
    v_report.target_type || ':' || v_report.target_id
      || case when v_removed > 0 then ' · удалено: ' || v_removed_kind else '' end
      || case when coalesce(p_note, '') <> '' then ' · ' || left(p_note, 300) else '' end
  );

  return jsonb_build_object(
    'ok', true,
    'status', p_action,
    'removed', v_removed,
    'removed_kind', v_removed_kind
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- Riders
-- ---------------------------------------------------------------------------
create or replace function public.admin_list_users(
  p_search text default '',
  p_limit integer default 100
) returns table (
  user_id        uuid,
  email          text,
  username       text,
  name           text,
  city           text,
  bike           text,
  xp             integer,
  is_blocked     boolean,
  blocked_reason text,
  blocked_at     timestamptz,
  is_demo        boolean,
  role           text,
  posts_count    bigint,
  created_at     timestamptz
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_q text := '%' || lower(coalesce(p_search, '')) || '%';
begin
  if not public.is_staff() then
    raise exception 'STAFF_REQUIRED' using errcode = '42501';
  end if;

  return query
  select
    u.id,
    coalesce(u.email, ''),
    coalesce(p.username, ''),
    coalesce(p.name, ''),
    coalesce(p.city, ''),
    coalesce(p.bike, ''),
    coalesce(p.xp, 0),
    coalesce(p.is_blocked, false),
    coalesce(p.blocked_reason, ''),
    p.blocked_at,
    coalesce(p.is_demo, false),
    (select a.role from public.admin_users a where a.user_id = u.id),
    (select count(*) from public.posts po where po.author_id = u.id),
    coalesce(p.created_at, u.created_at)
  from auth.users u
  left join public.profiles p on p.user_id = u.id
  where coalesce(p_search, '') = ''
     or lower(coalesce(u.email, '')) like v_q
     or lower(coalesce(p.username, '')) like v_q
     or lower(coalesce(p.name, '')) like v_q
     or lower(coalesce(p.city, '')) like v_q
  order by coalesce(p.created_at, u.created_at) desc
  limit least(greatest(coalesce(p_limit, 100), 1), 300);
end;
$$;

create or replace function public.admin_set_user_blocked(
  p_user_id uuid,
  p_blocked boolean,
  p_reason text default ''
) returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_reason text := left(coalesce(p_reason, ''), 200);
begin
  if not public.is_admin() then
    raise exception 'ADMIN_REQUIRED' using errcode = '42501';
  end if;
  if p_user_id = auth.uid() then
    raise exception 'CANNOT_BLOCK_SELF' using errcode = 'P0001';
  end if;
  update public.profiles
     set is_blocked = coalesce(p_blocked, false),
         blocked_reason = case when coalesce(p_blocked, false) then v_reason else '' end,
         blocked_at = case when coalesce(p_blocked, false) then now() else null end
   where user_id = p_user_id;
  if not found then
    raise exception 'USER_NOT_FOUND' using errcode = 'P0002';
  end if;

  perform public._admin_log(
    case when coalesce(p_blocked, false) then 'user_blocked' else 'user_unblocked' end,
    'rider',
    p_user_id::text,
    v_reason
  );
  return jsonb_build_object('ok', true, 'is_blocked', coalesce(p_blocked, false));
end;
$$;

-- Manual XP correction by an administrator (absolute value, audited).
create or replace function public.admin_set_user_xp(
  p_user_id uuid,
  p_xp integer,
  p_note text default ''
) returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_old integer;
begin
  if not public.is_admin() then
    raise exception 'ADMIN_REQUIRED' using errcode = '42501';
  end if;
  if p_xp is null or p_xp < 0 or p_xp > 1000000 then
    raise exception 'INVALID_XP' using errcode = '22023';
  end if;
  select xp into v_old from public.profiles where user_id = p_user_id for update;
  if not found then
    raise exception 'USER_NOT_FOUND' using errcode = 'P0002';
  end if;
  update public.profiles set xp = p_xp where user_id = p_user_id;

  perform public._admin_log(
    'xp_set',
    'rider',
    p_user_id::text,
    'XP ' || v_old::text || ' → ' || p_xp::text
      || case when coalesce(p_note, '') <> '' then ' · ' || left(p_note, 200) else '' end
  );
  return jsonb_build_object('ok', true, 'xp', p_xp, 'previous', v_old);
end;
$$;

-- ---------------------------------------------------------------------------
-- Content lists
-- ---------------------------------------------------------------------------
create or replace function public.admin_list_posts(
  p_search text default '',
  p_limit integer default 100
) returns table (
  id             uuid,
  author_id      uuid,
  author_name    text,
  author_username text,
  text           text,
  visibility     text,
  place_name     text,
  media_url      text,
  likes_count    bigint,
  comments_count bigint,
  created_at     timestamptz
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_q text := '%' || lower(coalesce(p_search, '')) || '%';
begin
  if not public.is_staff() then
    raise exception 'STAFF_REQUIRED' using errcode = '42501';
  end if;

  return query
  select
    p.id,
    p.author_id,
    coalesce(nullif(pr.name, ''), pr.username, 'Райдер'),
    coalesce(pr.username, ''),
    p.text,
    p.visibility,
    p.place_name,
    p.media_url,
    (select count(*) from public.post_likes l where l.post_id = p.id),
    (select count(*) from public.comments c where c.post_id = p.id),
    p.created_at
  from public.posts p
  left join public.profiles pr on pr.user_id = p.author_id
  where coalesce(p_search, '') = ''
     or lower(coalesce(p.text, '')) like v_q
     or lower(coalesce(p.place_name, '')) like v_q
     or lower(coalesce(pr.name, '')) like v_q
     or lower(coalesce(pr.username, '')) like v_q
  order by p.created_at desc
  limit least(greatest(coalesce(p_limit, 100), 1), 300);
end;
$$;

create or replace function public.admin_list_comments(
  p_search text default '',
  p_limit integer default 100
) returns table (
  id            uuid,
  post_id       uuid,
  author_id     uuid,
  author_name   text,
  text          text,
  post_preview  text,
  created_at    timestamptz
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_q text := '%' || lower(coalesce(p_search, '')) || '%';
begin
  if not public.is_staff() then
    raise exception 'STAFF_REQUIRED' using errcode = '42501';
  end if;

  return query
  select
    c.id,
    c.post_id,
    c.author_id,
    coalesce(nullif(pr.name, ''), pr.username, 'Райдер'),
    c.text,
    (select left(coalesce(po.text, 'Пост'), 120) from public.posts po where po.id = c.post_id),
    c.created_at
  from public.comments c
  left join public.profiles pr on pr.user_id = c.author_id
  where coalesce(p_search, '') = ''
     or lower(c.text) like v_q
     or lower(coalesce(pr.name, '')) like v_q
     or lower(coalesce(pr.username, '')) like v_q
  order by c.created_at desc
  limit least(greatest(coalesce(p_limit, 100), 1), 300);
end;
$$;

-- ---------------------------------------------------------------------------
-- Communities: clubs, places, help requests, voice rooms
-- ---------------------------------------------------------------------------
create or replace function public.admin_list_clubs(p_limit integer default 100)
returns table (
  id uuid, name text, city text, description text,
  owner_name text, members_count bigint, created_at timestamptz
)
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.is_staff() then
    raise exception 'STAFF_REQUIRED' using errcode = '42501';
  end if;
  return query
  select c.id, c.name, c.city, c.description,
         coalesce(nullif(op.name, ''), op.username, ''),
         (select count(*) from public.club_members m where m.club_id = c.id),
         c.created_at
    from public.clubs c
    left join public.profiles op on op.user_id = c.owner_id
   order by c.created_at desc
   limit least(greatest(coalesce(p_limit, 100), 1), 300);
end;
$$;

create or replace function public.admin_list_places(p_limit integer default 100)
returns table (
  id uuid, name text, category text, address text, description text,
  author_name text, created_at timestamptz
)
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.is_staff() then
    raise exception 'STAFF_REQUIRED' using errcode = '42501';
  end if;
  return query
  select pl.id, pl.name, pl.category, pl.address, pl.description,
         coalesce(nullif(cp.name, ''), cp.username, ''),
         pl.created_at
    from public.places pl
    left join public.profiles cp on cp.user_id = pl.created_by
   order by pl.created_at desc
   limit least(greatest(coalesce(p_limit, 100), 1), 300);
end;
$$;

create or replace function public.admin_list_help(p_limit integer default 100)
returns table (
  id uuid, title text, description text, category text, place_name text,
  status text, author_name text, created_at timestamptz
)
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.is_staff() then
    raise exception 'STAFF_REQUIRED' using errcode = '42501';
  end if;
  return query
  select h.id, h.title, h.description, h.category, h.place_name, h.status,
         coalesce(nullif(ap.name, ''), ap.username, ''),
         h.created_at
    from public.help_requests h
    left join public.profiles ap on ap.user_id = h.author_id
   order by h.created_at desc
   limit least(greatest(coalesce(p_limit, 100), 1), 300);
end;
$$;

create or replace function public.admin_list_rooms(p_limit integer default 100)
returns table (
  id uuid, title text, topic text, is_live boolean,
  host_name text, created_at timestamptz
)
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.is_staff() then
    raise exception 'STAFF_REQUIRED' using errcode = '42501';
  end if;
  return query
  select r.id, r.title, r.topic, r.is_live,
         coalesce(nullif(hp.name, ''), hp.username, ''),
         r.created_at
    from public.voice_rooms r
    left join public.profiles hp on hp.user_id = r.host_id
   order by r.created_at desc
   limit least(greatest(coalesce(p_limit, 100), 1), 300);
end;
$$;

-- ---------------------------------------------------------------------------
-- Generic content removal (whitelisted kinds only)
-- ---------------------------------------------------------------------------
create or replace function public.admin_delete_entity(
  p_kind text,
  p_id uuid
) returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_deleted integer := 0;
  v_label text := p_kind || ':' || p_id::text;
begin
  if not public.is_staff() then
    raise exception 'STAFF_REQUIRED' using errcode = '42501';
  end if;

  case p_kind
    when 'post' then
      delete from public.posts where id = p_id;
      get diagnostics v_deleted = row_count;
    when 'comment' then
      delete from public.comments where id = p_id;
      get diagnostics v_deleted = row_count;
    when 'club' then
      delete from public.clubs where id = p_id;
      get diagnostics v_deleted = row_count;
    when 'place' then
      delete from public.places where id = p_id;
      get diagnostics v_deleted = row_count;
    when 'help' then
      delete from public.help_requests where id = p_id;
      get diagnostics v_deleted = row_count;
    when 'room' then
      delete from public.voice_rooms where id = p_id;
      get diagnostics v_deleted = row_count;
    when 'route' then
      delete from public.routes where id = p_id;
      get diagnostics v_deleted = row_count;
    else
      raise exception 'UNKNOWN_KIND' using errcode = '22023';
  end case;

  if v_deleted > 0 then
    perform public._admin_log('delete_' || p_kind, p_kind, p_id::text, v_label);
  end if;
  return jsonb_build_object('ok', v_deleted > 0, 'deleted', v_deleted);
end;
$$;

-- ---------------------------------------------------------------------------
-- Audit log feed
-- ---------------------------------------------------------------------------
create or replace function public.admin_list_audit(p_limit integer default 100)
returns table (
  id uuid, actor_id uuid, actor_name text, action text,
  target_type text, target_id text, details text, created_at timestamptz
)
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.is_staff() then
    raise exception 'STAFF_REQUIRED' using errcode = '42501';
  end if;
  return query
  select l.id, l.actor_id, l.actor_name, l.action, l.target_type,
         l.target_id, l.details, l.created_at
    from public.admin_audit_log l
   order by l.created_at desc
   limit least(greatest(coalesce(p_limit, 100), 1), 500);
end;
$$;

-- ---------------------------------------------------------------------------
-- Function privileges
-- ---------------------------------------------------------------------------
revoke all on function public._admin_log(text, text, text, text) from public, anon, authenticated;
revoke all on function public.is_staff() from public, anon;
revoke all on function public.is_admin() from public, anon;
grant execute on function public.is_staff() to authenticated;
grant execute on function public.is_admin() to authenticated;

revoke all on function public.admin_me() from public, anon;
revoke all on function public.admin_stats() from public, anon;
revoke all on function public.admin_list_reports(text, integer) from public, anon;
revoke all on function public.admin_resolve_report(uuid, text, text) from public, anon;
revoke all on function public.admin_list_users(text, integer) from public, anon;
revoke all on function public.admin_set_user_blocked(uuid, boolean, text) from public, anon;
revoke all on function public.admin_set_user_xp(uuid, integer, text) from public, anon;
revoke all on function public.admin_list_posts(text, integer) from public, anon;
revoke all on function public.admin_list_comments(text, integer) from public, anon;
revoke all on function public.admin_list_clubs(integer) from public, anon;
revoke all on function public.admin_list_places(integer) from public, anon;
revoke all on function public.admin_list_help(integer) from public, anon;
revoke all on function public.admin_list_rooms(integer) from public, anon;
revoke all on function public.admin_delete_entity(text, uuid) from public, anon;
revoke all on function public.admin_list_audit(integer) from public, anon;

grant execute on function public.admin_me() to authenticated;
grant execute on function public.admin_stats() to authenticated;
grant execute on function public.admin_list_reports(text, integer) to authenticated;
grant execute on function public.admin_resolve_report(uuid, text, text) to authenticated;
grant execute on function public.admin_list_users(text, integer) to authenticated;
grant execute on function public.admin_set_user_blocked(uuid, boolean, text) to authenticated;
grant execute on function public.admin_set_user_xp(uuid, integer, text) to authenticated;
grant execute on function public.admin_list_posts(text, integer) to authenticated;
grant execute on function public.admin_list_comments(text, integer) to authenticated;
grant execute on function public.admin_list_clubs(integer) to authenticated;
grant execute on function public.admin_list_places(integer) to authenticated;
grant execute on function public.admin_list_help(integer) to authenticated;
grant execute on function public.admin_list_rooms(integer) to authenticated;
grant execute on function public.admin_delete_entity(text, uuid) to authenticated;
grant execute on function public.admin_list_audit(integer) to authenticated;

-- =============================================================================
-- Still not included (Phase 2): mobile client sync with Supabase, storage
-- moderation policies for quest-photos, LiveKit token function.
-- =============================================================================
