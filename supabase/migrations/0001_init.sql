-- =============================================================================
-- RIDEON · 0001_init.sql
-- Server architecture DRAFT for Supabase (PostgreSQL + PostGIS + RLS).
--
-- STATUS: not applied and not tested against a live Supabase project yet.
-- Apply with `supabase db push` (or `supabase migration up` locally) after
-- creating a project and enabling the PostGIS extension.
--
-- Security model
--   * Every table has Row Level Security enabled. Nothing is public by default.
--   * Location sharing is opt-in (`privacy_settings.show_on_map = false` by
--     default). Riders only appear in `nearby_riders()` when they opted in.
--   * The exact home point lives in `user_homes`, readable ONLY by its owner.
--     It is never returned by any RPC; only a 1-decimal mask is exposed.
--   * `nearby_riders()` returns coarse (2-decimal ≈ 1.1 km) positions and
--     rounded distances, and suppresses riders who are inside their own home
--     hiding radius or inside the caller's home radius.
--   * XP is a server-side ledger (`xp_events`). Clients cannot write XP.
--     Rewards are for participation only — never for speed.
--   * Photo quests require an explicit stop confirmation AND server-side
--     geofence validation (`submit_photo_quest`).
--   * RIDEON is not an emergency service. Nothing here dispatches rescue.
-- =============================================================================

create extension if not exists postgis;
create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------------
-- Generic helpers
-- ---------------------------------------------------------------------------
create or replace function public.touch_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- Profiles & privacy
-- ---------------------------------------------------------------------------
create table if not exists public.profiles (
  user_id      uuid primary key references auth.users (id) on delete cascade,
  username     text not null unique check (username ~ '^[a-zA-Z0-9_]{3,24}$'),
  name         text not null check (char_length(name) between 2 and 40),
  bio          text not null default '' check (char_length(bio) <= 300),
  city         text not null default '',
  bike         text not null default '',
  avatar_url   text,
  cover_asset  text not null default 'assets/photos/cover_05.jpg',
  xp           integer not null default 0 check (xp >= 0),
  is_demo      boolean not null default false,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);

create trigger profiles_touch
  before update on public.profiles
  for each row execute function public.touch_updated_at();

create table if not exists public.privacy_settings (
  user_id             uuid primary key references auth.users (id) on delete cascade,
  show_on_map         boolean not null default false, -- opt-in, default OFF
  share_with_friends  boolean not null default false, -- separate opt-in
  nearby_enabled      boolean not null default true,
  push_enabled        boolean not null default true,
  hide_home_radius_m  integer not null default 1000
                      check (hide_home_radius_m between 500 and 5000),
  language            text not null default 'ru' check (language in ('ru', 'en')),
  updated_at          timestamptz not null default now()
);

create trigger privacy_settings_touch
  before update on public.privacy_settings
  for each row execute function public.touch_updated_at();

-- Private home point. Owner-only under RLS; no other role may select it.
create table if not exists public.user_homes (
  user_id     uuid primary key references auth.users (id) on delete cascade,
  home        geography(Point, 4326) not null,
  label       text not null default '' check (char_length(label) <= 60),
  updated_at  timestamptz not null default now()
);

-- Latest shared position (written only through update_my_location()).
create table if not exists public.live_locations (
  user_id     uuid primary key references auth.users (id) on delete cascade,
  position    geography(Point, 4326) not null,
  accuracy_m  double precision check (accuracy_m is null or (accuracy_m >= 0 and accuracy_m <= 10000)),
  updated_at  timestamptz not null default now()
);

-- Explicit, revocable consent log for geolocation sharing.
create table if not exists public.location_consents (
  user_id     uuid not null references auth.users (id) on delete cascade,
  scope       text not null check (scope in ('share_location', 'share_with_friends', 'home_storage')),
  granted     boolean not null,
  changed_at  timestamptz not null default now(),
  primary key (user_id, scope)
);

-- ---------------------------------------------------------------------------
-- Social graph
-- ---------------------------------------------------------------------------
create table if not exists public.follows (
  follower_id  uuid not null references auth.users (id) on delete cascade,
  following_id uuid not null references auth.users (id) on delete cascade,
  created_at   timestamptz not null default now(),
  primary key (follower_id, following_id),
  check (follower_id <> following_id)
);

-- ---------------------------------------------------------------------------
-- XP ledger (server-authoritative, rewards only for participation)
-- ---------------------------------------------------------------------------
create table if not exists public.xp_events (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references auth.users (id) on delete cascade,
  amount      integer not null check (amount > 0 and amount <= 500),
  reason      text not null,
  ref_id      uuid not null,
  created_at  timestamptz not null default now(),
  unique (user_id, reason, ref_id)
);

create index if not exists xp_events_user_idx on public.xp_events (user_id, created_at desc);

create or replace function public.award_xp(
  p_user uuid,
  p_amount integer,
  p_reason text,
  p_ref uuid
) returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_inserted integer;
begin
  if p_amount is null or p_amount <= 0 or p_amount > 500 then
    return false;
  end if;
  insert into public.xp_events (user_id, amount, reason, ref_id)
  values (p_user, p_amount, p_reason, p_ref)
  on conflict (user_id, reason, ref_id) do nothing;
  get diagnostics v_inserted = row_count;
  return v_inserted > 0;
end;
$$;

create or replace function public.apply_xp_event()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.profiles
     set xp = xp + new.amount
   where user_id = new.user_id;
  return new;
end;
$$;

create trigger xp_events_apply
  after insert on public.xp_events
  for each row execute function public.apply_xp_event();

-- ---------------------------------------------------------------------------
-- Posts, comments, reactions
-- ---------------------------------------------------------------------------
create table if not exists public.posts (
  id           uuid primary key default gen_random_uuid(),
  author_id    uuid not null references auth.users (id) on delete cascade,
  text         text not null default '' check (char_length(text) <= 2000),
  media_url    text,
  place_name   text not null default '',
  tags         text[] not null default '{}',
  visibility   text not null default 'public' check (visibility in ('public', 'followers')),
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  check (char_length(text) > 0 or media_url is not null)
);

create index if not exists posts_author_idx on public.posts (author_id, created_at desc);
create index if not exists posts_created_idx on public.posts (created_at desc);

create table if not exists public.comments (
  id          uuid primary key default gen_random_uuid(),
  post_id     uuid not null references public.posts (id) on delete cascade,
  author_id   uuid not null references auth.users (id) on delete cascade,
  text        text not null check (char_length(text) between 1 and 1000),
  created_at  timestamptz not null default now()
);

create index if not exists comments_post_idx on public.comments (post_id, created_at);

create table if not exists public.post_likes (
  post_id     uuid not null references public.posts (id) on delete cascade,
  user_id     uuid not null references auth.users (id) on delete cascade,
  created_at  timestamptz not null default now(),
  primary key (post_id, user_id)
);

create table if not exists public.saved_posts (
  post_id    uuid not null references public.posts (id) on delete cascade,
  user_id    uuid not null references auth.users (id) on delete cascade,
  saved_at   timestamptz not null default now(),
  primary key (post_id, user_id)
);

-- +15 XP for a post, +3 XP for a comment (participation, never for speed).
create or replace function public.posts_after_insert()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  perform public.award_xp(new.author_id, 15, 'post', new.id);
  return new;
end;
$$;

create trigger posts_award_xp
  after insert on public.posts
  for each row execute function public.posts_after_insert();

create or replace function public.comments_after_insert()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  perform public.award_xp(new.author_id, 3, 'comment', new.id);
  return new;
end;
$$;

create trigger comments_award_xp
  after insert on public.comments
  for each row execute function public.comments_after_insert();

-- ---------------------------------------------------------------------------
-- Routes
-- ---------------------------------------------------------------------------
create table if not exists public.routes (
  id            uuid primary key default gen_random_uuid(),
  author_id     uuid not null references auth.users (id) on delete cascade,
  title         text not null check (char_length(title) between 1 and 80),
  description   text not null default '',
  distance_km   double precision not null check (distance_km >= 0),
  duration_min  integer not null default 0 check (duration_min >= 0),
  difficulty    text not null default 'medium' check (difficulty in ('easy', 'medium', 'hard')),
  cover_asset   text not null default 'assets/photos/cover_01.jpg',
  tags          text[] not null default '{}',
  points        jsonb not null default '[]'::jsonb, -- [{ "lat": number, "lng": number }]
  is_public     boolean not null default true,
  created_at    timestamptz not null default now()
);

create index if not exists routes_author_idx on public.routes (author_id, created_at desc);

-- ---------------------------------------------------------------------------
-- Garage
-- ---------------------------------------------------------------------------
create table if not exists public.bikes (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references auth.users (id) on delete cascade,
  name         text not null,
  brand        text not null default '',
  model        text not null default '',
  year         integer check (year is null or year between 1900 and 2100),
  mileage_km   integer not null default 0 check (mileage_km >= 0),
  plate        text not null default '',
  notes        text not null default '',
  cover_asset  text not null default 'assets/photos/cover_02.jpg',
  added_at     timestamptz not null default now()
);

create table if not exists public.maintenance_items (
  id        uuid primary key default gen_random_uuid(),
  bike_id   uuid not null references public.bikes (id) on delete cascade,
  user_id   uuid not null references auth.users (id) on delete cascade,
  title     text not null check (char_length(title) between 1 and 120),
  note      text not null default '',
  due_km    integer check (due_km is null or due_km >= 0),
  due_date  date,
  done      boolean not null default false,
  done_at   timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists maintenance_user_idx on public.maintenance_items (user_id, done);

-- +10 XP for adding a bike (once per bike), +5 XP for a completed service item.
create or replace function public.bikes_after_insert()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  perform public.award_xp(new.user_id, 10, 'bike_add', new.id);
  return new;
end;
$$;

create trigger bikes_award_xp
  after insert on public.bikes
  for each row execute function public.bikes_after_insert();

create or replace function public.maintenance_after_update()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.done and not old.done then
    new.done_at = now();
    perform public.award_xp(new.user_id, 5, 'maintenance_done', new.id);
  end if;
  return new;
end;
$$;

create trigger maintenance_done_award_xp
  before update on public.maintenance_items
  for each row execute function public.maintenance_after_update();

-- ---------------------------------------------------------------------------
-- Trips (private by default: only the owner can read their own trips)
-- ---------------------------------------------------------------------------
create table if not exists public.trips (
  id              uuid primary key default gen_random_uuid(),
  user_id         uuid not null references auth.users (id) on delete cascade,
  title           text not null default 'Поездка',
  started_at      timestamptz not null,
  finished_at     timestamptz,
  distance_km     double precision not null default 0 check (distance_km >= 0),
  duration_sec    integer not null default 0 check (duration_sec >= 0),
  avg_speed_kmh   double precision not null default 0, -- informational only,
  max_speed_kmh   double precision not null default 0, -- never used for XP
  xp_earned       integer not null default 0,
  note            text not null default '',
  cover_asset     text not null default 'assets/photos/cover_09.jpg',
  track           geography(LineString, 4326),
  is_demo         boolean not null default false,
  created_at      timestamptz not null default now()
);

create index if not exists trips_user_idx on public.trips (user_id, started_at desc);

-- XP is decided by the server: +20 for a real recorded trip, 0 for demo data.
create or replace function public.trips_before_insert()
returns trigger
language plpgsql
as $$
begin
  new.xp_earned = case when new.is_demo then 0 else 20 end;
  return new;
end;
$$;

create trigger trips_set_xp
  before insert on public.trips
  for each row execute function public.trips_before_insert();

create or replace function public.trips_after_insert()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if not new.is_demo then
    perform public.award_xp(new.user_id, new.xp_earned, 'trip_real', new.id);
  end if;
  return new;
end;
$$;

create trigger trips_award_xp
  after insert on public.trips
  for each row execute function public.trips_after_insert();

-- ---------------------------------------------------------------------------
-- Clubs
-- ---------------------------------------------------------------------------
create table if not exists public.clubs (
  id           uuid primary key default gen_random_uuid(),
  name         text not null check (char_length(name) between 2 and 60),
  description  text not null default '',
  city         text not null default '',
  cover_asset  text not null default 'assets/photos/cover_03.jpg',
  tags         text[] not null default '{}',
  owner_id     uuid not null references auth.users (id) on delete cascade,
  created_at   timestamptz not null default now()
);

create table if not exists public.club_members (
  club_id    uuid not null references public.clubs (id) on delete cascade,
  user_id    uuid not null references auth.users (id) on delete cascade,
  role       text not null default 'member' check (role in ('owner', 'moderator', 'member')),
  joined_at  timestamptz not null default now(),
  primary key (club_id, user_id)
);

-- ---------------------------------------------------------------------------
-- Places & meets
-- ---------------------------------------------------------------------------
create table if not exists public.places (
  id           uuid primary key default gen_random_uuid(),
  name         text not null,
  category     text not null default 'other',
  description  text not null default '',
  address      text not null default '',
  position     geography(Point, 4326) not null,
  cover_asset  text not null default 'assets/photos/cover_04.jpg',
  created_by   uuid references auth.users (id) on delete set null,
  is_public    boolean not null default true,
  created_at   timestamptz not null default now()
);

create index if not exists places_position_idx on public.places using gist (position);

create table if not exists public.meets (
  id          uuid primary key default gen_random_uuid(),
  host_id     uuid not null references auth.users (id) on delete cascade,
  club_id     uuid references public.clubs (id) on delete set null,
  title       text not null check (char_length(title) between 2 and 80),
  description text not null default '',
  place_name  text not null default '',
  position    geography(Point, 4326) not null,
  starts_at   timestamptz not null,
  seats       integer not null default 5 check (seats between 2 and 20),
  cover_asset text not null default 'assets/photos/cover_06.jpg',
  created_at  timestamptz not null default now()
);

create table if not exists public.meet_participants (
  meet_id     uuid not null references public.meets (id) on delete cascade,
  user_id     uuid not null references auth.users (id) on delete cascade,
  joined_at   timestamptz not null default now(),
  primary key (meet_id, user_id)
);

-- ---------------------------------------------------------------------------
-- Chats, messages, voice rooms
-- ---------------------------------------------------------------------------
create table if not exists public.chats (
  id          uuid primary key default gen_random_uuid(),
  title       text not null default '',
  is_group    boolean not null default false,
  club_id     uuid references public.clubs (id) on delete set null,
  created_by  uuid references auth.users (id) on delete set null,
  created_at  timestamptz not null default now()
);

create table if not exists public.chat_members (
  chat_id      uuid not null references public.chats (id) on delete cascade,
  user_id      uuid not null references auth.users (id) on delete cascade,
  role         text not null default 'member' check (role in ('owner', 'admin', 'member')),
  last_read_at timestamptz,
  joined_at    timestamptz not null default now(),
  primary key (chat_id, user_id)
);

create table if not exists public.messages (
  id          uuid primary key default gen_random_uuid(),
  chat_id     uuid not null references public.chats (id) on delete cascade,
  author_id   uuid not null references auth.users (id) on delete cascade,
  text        text not null check (char_length(text) between 1 and 4000),
  created_at  timestamptz not null default now()
);

create index if not exists messages_chat_idx on public.messages (chat_id, created_at desc);

-- +1 XP per sent message, capped at 20 XP per day to prevent farming.
create or replace function public.messages_after_insert()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_today_xp integer;
begin
  select coalesce(sum(amount), 0)
    into v_today_xp
    from public.xp_events
   where user_id = new.author_id
     and reason = 'chat_message'
     and created_at >= date_trunc('day', now());
  if v_today_xp < 20 then
    perform public.award_xp(new.author_id, 1, 'chat_message', new.id);
  end if;
  return new;
end;
$$;

create trigger messages_award_xp
  after insert on public.messages
  for each row execute function public.messages_after_insert();

create table if not exists public.voice_rooms (
  id           uuid primary key default gen_random_uuid(),
  host_id      uuid not null references auth.users (id) on delete cascade,
  club_id      uuid references public.clubs (id) on delete set null,
  title        text not null check (char_length(title) between 2 and 80),
  topic        text not null default '',
  cover_asset  text not null default 'assets/photos/cover_07.jpg',
  is_live      boolean not null default false, -- only the LiveKit webhook/edge function may set true
  livekit_room text,
  created_at   timestamptz not null default now()
);

create table if not exists public.voice_room_participants (
  room_id   uuid not null references public.voice_rooms (id) on delete cascade,
  user_id   uuid not null references auth.users (id) on delete cascade,
  role      text not null default 'listener' check (role in ('host', 'speaker', 'listener')),
  joined_at timestamptz not null default now(),
  primary key (room_id, user_id)
);

-- ---------------------------------------------------------------------------
-- Quests & photo verification
-- ---------------------------------------------------------------------------
create table if not exists public.quests (
  id           uuid primary key default gen_random_uuid(),
  title        text not null,
  description  text not null default '',
  type         text not null check (type in ('daily', 'team', 'photo')),
  xp           integer not null check (xp between 0 and 500),
  target       integer not null default 1 check (target > 0),
  icon_key     text not null default 'flag',
  position     geography(Point, 4326),
  radius_m     integer check (radius_m is null or radius_m between 50 and 5000),
  active_from  timestamptz not null default now(),
  active_to    timestamptz,
  created_at   timestamptz not null default now(),
  check (type <> 'photo' or (position is not null and radius_m is not null))
);

create table if not exists public.quest_progress (
  quest_id     uuid not null references public.quests (id) on delete cascade,
  user_id      uuid not null references auth.users (id) on delete cascade,
  progress     integer not null default 0 check (progress >= 0),
  completed_at timestamptz,
  claimed_at   timestamptz,
  updated_at   timestamptz not null default now(),
  primary key (quest_id, user_id)
);

create table if not exists public.photo_quest_submissions (
  id                 uuid primary key default gen_random_uuid(),
  quest_id           uuid not null references public.quests (id) on delete cascade,
  user_id            uuid not null references auth.users (id) on delete cascade,
  photo_url          text not null,
  position           geography(Point, 4326) not null,
  distance_m         double precision not null,
  stopped_confirmed  boolean not null check (stopped_confirmed),
  verification       text not null default 'on_device_stop' check (verification in ('on_device_stop', 'manual_review')),
  status             text not null default 'accepted' check (status in ('accepted', 'rejected', 'manual_review')),
  created_at         timestamptz not null default now()
);

create index if not exists photo_submissions_quest_idx on public.photo_quest_submissions (quest_id, user_id);

-- ---------------------------------------------------------------------------
-- Achievements
-- ---------------------------------------------------------------------------
create table if not exists public.achievements (
  id           text primary key,
  title        text not null,
  description  text not null default '',
  icon_key     text not null default 'star',
  target       integer not null default 1 check (target > 0),
  xp           integer not null default 0 check (xp between 0 and 500)
);

create table if not exists public.user_achievements (
  user_id        uuid not null references auth.users (id) on delete cascade,
  achievement_id text not null references public.achievements (id) on delete cascade,
  progress       integer not null default 0,
  unlocked_at    timestamptz,
  primary key (user_id, achievement_id)
);

-- ---------------------------------------------------------------------------
-- Mutual aid (NOT an emergency service)
-- ---------------------------------------------------------------------------
create table if not exists public.help_requests (
  id           uuid primary key default gen_random_uuid(),
  author_id    uuid not null references auth.users (id) on delete cascade,
  title        text not null check (char_length(title) between 2 and 120),
  description  text not null default '',
  category     text not null default 'other',
  place_name   text not null default '',
  position     geography(Point, 4326) not null,
  status       text not null default 'open' check (status in ('open', 'onway', 'resolved')),
  created_at   timestamptz not null default now(),
  resolved_at  timestamptz
);

create table if not exists public.help_responses (
  request_id  uuid not null references public.help_requests (id) on delete cascade,
  user_id     uuid not null references auth.users (id) on delete cascade,
  message     text not null default '',
  created_at  timestamptz not null default now(),
  primary key (request_id, user_id)
);

-- ---------------------------------------------------------------------------
-- Notifications, push tokens, reports
-- ---------------------------------------------------------------------------
create table if not exists public.notifications (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references auth.users (id) on delete cascade,
  title       text not null,
  body        text not null default '',
  kind        text not null default 'system',
  read        boolean not null default false,
  created_at  timestamptz not null default now()
);

create index if not exists notifications_user_idx on public.notifications (user_id, created_at desc);

create table if not exists public.push_tokens (
  user_id     uuid not null references auth.users (id) on delete cascade,
  token       text not null, -- FCM / APNs device token, never logged
  platform    text not null check (platform in ('android', 'ios')),
  updated_at  timestamptz not null default now(),
  primary key (user_id, token)
);

create table if not exists public.reports (
  id           uuid primary key default gen_random_uuid(),
  reporter_id  uuid not null references auth.users (id) on delete cascade,
  target_type  text not null check (target_type in ('post', 'comment', 'rider', 'message', 'club', 'route', 'place', 'help')),
  target_id    text not null,
  reason       text not null,
  comment      text not null default '',
  status       text not null default 'pending' check (status in ('pending', 'reviewing', 'actioned', 'rejected')),
  created_at   timestamptz not null default now(),
  reviewed_at  timestamptz
);

-- ---------------------------------------------------------------------------
-- Auth trigger: create profile + default (private) privacy settings
-- ---------------------------------------------------------------------------
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_username text;
begin
  v_username := coalesce(
    nullif(new.raw_user_meta_data ->> 'username', ''),
    'rider_' || substr(replace(new.id::text, '-', ''), 1, 8)
  );
  -- Guarantee format/uniqueness even for unusual metadata.
  if v_username !~ '^[a-zA-Z0-9_]{3,24}$' then
    v_username := 'rider_' || substr(replace(new.id::text, '-', ''), 1, 8);
  end if;
  insert into public.profiles (user_id, username, name)
  values (
    new.id,
    v_username,
    coalesce(nullif(new.raw_user_meta_data ->> 'name', ''), 'Райдер')
  )
  on conflict (user_id) do nothing;
  insert into public.privacy_settings (user_id)
  values (new.id)
  on conflict (user_id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------------
-- ROW LEVEL SECURITY
-- ---------------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.privacy_settings enable row level security;
alter table public.user_homes enable row level security;
alter table public.live_locations enable row level security;
alter table public.location_consents enable row level security;
alter table public.follows enable row level security;
alter table public.xp_events enable row level security;
alter table public.posts enable row level security;
alter table public.comments enable row level security;
alter table public.post_likes enable row level security;
alter table public.saved_posts enable row level security;
alter table public.routes enable row level security;
alter table public.bikes enable row level security;
alter table public.maintenance_items enable row level security;
alter table public.trips enable row level security;
alter table public.clubs enable row level security;
alter table public.club_members enable row level security;
alter table public.places enable row level security;
alter table public.meets enable row level security;
alter table public.meet_participants enable row level security;
alter table public.chats enable row level security;
alter table public.chat_members enable row level security;
alter table public.messages enable row level security;
alter table public.voice_rooms enable row level security;
alter table public.voice_room_participants enable row level security;
alter table public.quests enable row level security;
alter table public.quest_progress enable row level security;
alter table public.photo_quest_submissions enable row level security;
alter table public.achievements enable row level security;
alter table public.user_achievements enable row level security;
alter table public.help_requests enable row level security;
alter table public.help_responses enable row level security;
alter table public.notifications enable row level security;
alter table public.push_tokens enable row level security;
alter table public.reports enable row level security;

-- Helper predicate: caller is a member of the chat.
create or replace function public.is_chat_member(p_chat uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.chat_members cm
     where cm.chat_id = p_chat and cm.user_id = auth.uid()
  );
$$;

-- profiles: readable by signed-in riders; only the owner edits safe fields.
create policy profiles_select on public.profiles
  for select to authenticated using (true);
create policy profiles_insert_own on public.profiles
  for insert to authenticated with check (user_id = auth.uid());
create policy profiles_update_own on public.profiles
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

-- XP and demo flags must never be writable by clients.
revoke insert, update on public.profiles from anon, authenticated;
grant select on public.profiles to authenticated;
grant insert (user_id, username, name, bio, city, bike, avatar_url, cover_asset)
  on public.profiles to authenticated;
grant update (username, name, bio, city, bike, avatar_url, cover_asset)
  on public.profiles to authenticated;

create policy privacy_select_own on public.privacy_settings
  for select to authenticated using (user_id = auth.uid());
create policy privacy_insert_own on public.privacy_settings
  for insert to authenticated with check (user_id = auth.uid());
create policy privacy_update_own on public.privacy_settings
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Home point: strictly owner-only. No policy lets anyone else read it.
create policy user_homes_select_own on public.user_homes
  for select to authenticated using (user_id = auth.uid());
create policy user_homes_insert_own on public.user_homes
  for insert to authenticated with check (user_id = auth.uid());
create policy user_homes_update_own on public.user_homes
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy user_homes_delete_own on public.user_homes
  for delete to authenticated using (user_id = auth.uid());

-- Live location: owner reads own row; other riders only via nearby_riders().
create policy live_locations_select_own on public.live_locations
  for select to authenticated using (user_id = auth.uid());
create policy live_locations_delete_own on public.live_locations
  for delete to authenticated using (user_id = auth.uid());

create policy location_consents_own on public.location_consents
  for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

-- follows: visible to signed-in users; only the follower manages own edges.
create policy follows_select on public.follows
  for select to authenticated using (true);
create policy follows_insert_own on public.follows
  for insert to authenticated with check (follower_id = auth.uid());
create policy follows_delete_own on public.follows
  for delete to authenticated using (follower_id = auth.uid());

-- xp_events: read own ledger only; inserts happen exclusively via award_xp().
create policy xp_events_select_own on public.xp_events
  for select to authenticated using (user_id = auth.uid());

-- posts
create policy posts_select on public.posts
  for select to authenticated using (
    visibility = 'public'
    or author_id = auth.uid()
    or (
      visibility = 'followers'
      and exists (
        select 1 from public.follows f
         where f.follower_id = auth.uid() and f.following_id = posts.author_id
      )
    )
  );
create policy posts_insert_own on public.posts
  for insert to authenticated with check (author_id = auth.uid());
create policy posts_update_own on public.posts
  for update to authenticated using (author_id = auth.uid()) with check (author_id = auth.uid());
create policy posts_delete_own on public.posts
  for delete to authenticated using (author_id = auth.uid());

create policy comments_select on public.comments
  for select to authenticated using (
    exists (select 1 from public.posts p where p.id = comments.post_id)
  );
create policy comments_insert_own on public.comments
  for insert to authenticated with check (
    author_id = auth.uid()
    and exists (select 1 from public.posts p where p.id = comments.post_id and p.visibility = 'public' or p.author_id = auth.uid())
  );
create policy comments_delete_own on public.comments
  for delete to authenticated using (author_id = auth.uid());

create policy post_likes_select on public.post_likes
  for select to authenticated using (true);
create policy post_likes_insert_own on public.post_likes
  for insert to authenticated with check (user_id = auth.uid());
create policy post_likes_delete_own on public.post_likes
  for delete to authenticated using (user_id = auth.uid());

create policy saved_posts_own on public.saved_posts
  for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

-- routes: public routes readable by all signed-in riders; owner manages.
create policy routes_select on public.routes
  for select to authenticated using (is_public or author_id = auth.uid());
create policy routes_insert_own on public.routes
  for insert to authenticated with check (author_id = auth.uid());
create policy routes_update_own on public.routes
  for update to authenticated using (author_id = auth.uid()) with check (author_id = auth.uid());
create policy routes_delete_own on public.routes
  for delete to authenticated using (author_id = auth.uid());

-- garage: private to owner
create policy bikes_own on public.bikes
  for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy maintenance_own on public.maintenance_items
  for all to authenticated using (
    user_id = auth.uid()
    and exists (select 1 from public.bikes b where b.id = maintenance_items.bike_id and b.user_id = auth.uid())
  ) with check (
    user_id = auth.uid()
    and exists (select 1 from public.bikes b where b.id = maintenance_items.bike_id and b.user_id = auth.uid())
  );

-- trips: private to owner
create policy trips_own on public.trips
  for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

-- clubs
create policy clubs_select on public.clubs
  for select to authenticated using (true);
create policy clubs_insert_own on public.clubs
  for insert to authenticated with check (owner_id = auth.uid());
create policy clubs_update_owner on public.clubs
  for update to authenticated using (owner_id = auth.uid()) with check (owner_id = auth.uid());
create policy clubs_delete_owner on public.clubs
  for delete to authenticated using (owner_id = auth.uid());

create policy club_members_select on public.club_members
  for select to authenticated using (true);
create policy club_members_insert_own on public.club_members
  for insert to authenticated with check (user_id = auth.uid());
create policy club_members_delete_own on public.club_members
  for delete to authenticated using (user_id = auth.uid());

-- places
create policy places_select on public.places
  for select to authenticated using (is_public or created_by = auth.uid());
create policy places_insert_own on public.places
  for insert to authenticated with check (created_by = auth.uid());
create policy places_update_own on public.places
  for update to authenticated using (created_by = auth.uid()) with check (created_by = auth.uid());

-- meets
create policy meets_select on public.meets
  for select to authenticated using (true);
create policy meets_insert_own on public.meets
  for insert to authenticated with check (host_id = auth.uid());
create policy meets_update_host on public.meets
  for update to authenticated using (host_id = auth.uid()) with check (host_id = auth.uid());
create policy meets_delete_host on public.meets
  for delete to authenticated using (host_id = auth.uid());

create policy meet_participants_select on public.meet_participants
  for select to authenticated using (true);
create policy meet_participants_insert_own on public.meet_participants
  for insert to authenticated with check (user_id = auth.uid());
create policy meet_participants_delete_own on public.meet_participants
  for delete to authenticated using (user_id = auth.uid());

-- chats & messages
create policy chats_select_member on public.chats
  for select to authenticated using (public.is_chat_member(id));
create policy chats_insert_authenticated on public.chats
  for insert to authenticated with check (created_by = auth.uid());
create policy chat_members_select_member on public.chat_members
  for select to authenticated using (public.is_chat_member(chat_id) or user_id = auth.uid());
create policy chat_members_insert_own on public.chat_members
  for insert to authenticated with check (user_id = auth.uid());
create policy messages_select_member on public.messages
  for select to authenticated using (public.is_chat_member(chat_id));
create policy messages_insert_member on public.messages
  for insert to authenticated with check (
    author_id = auth.uid() and public.is_chat_member(chat_id)
  );

-- voice rooms
create policy voice_rooms_select on public.voice_rooms
  for select to authenticated using (true);
create policy voice_rooms_insert_own on public.voice_rooms
  for insert to authenticated with check (host_id = auth.uid() and is_live = false);
create policy voice_rooms_update_host on public.voice_rooms
  for update to authenticated using (host_id = auth.uid()) with check (host_id = auth.uid() and is_live = false);
create policy voice_rooms_delete_host on public.voice_rooms
  for delete to authenticated using (host_id = auth.uid());
create policy voice_participants_select on public.voice_room_participants
  for select to authenticated using (true);
create policy voice_participants_own on public.voice_room_participants
  for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

-- quests
create policy quests_select on public.quests
  for select to authenticated using (true);
create policy quest_progress_select on public.quest_progress
  for select to authenticated using (true);
create policy quest_progress_insert_own on public.quest_progress
  for insert to authenticated with check (user_id = auth.uid());
create policy quest_progress_update_own on public.quest_progress
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

create policy photo_submissions_select_own on public.photo_quest_submissions
  for select to authenticated using (user_id = auth.uid());

create policy achievements_select on public.achievements
  for select to authenticated using (true);
create policy user_achievements_select on public.user_achievements
  for select to authenticated using (true);
create policy user_achievements_insert_own on public.user_achievements
  for insert to authenticated with check (user_id = auth.uid());
create policy user_achievements_update_own on public.user_achievements
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

-- mutual aid
create policy help_requests_select on public.help_requests
  for select to authenticated using (true);
create policy help_requests_insert_own on public.help_requests
  for insert to authenticated with check (author_id = auth.uid() and status = 'open');
create policy help_requests_update_own on public.help_requests
  for update to authenticated using (author_id = auth.uid()) with check (author_id = auth.uid());

create policy help_responses_select on public.help_responses
  for select to authenticated using (true);
create policy help_responses_insert_own on public.help_responses
  for insert to authenticated with check (user_id = auth.uid());
create policy help_responses_delete_own on public.help_responses
  for delete to authenticated using (user_id = auth.uid());

-- notifications: owner only; inserts are server-side (service role / triggers).
create policy notifications_select_own on public.notifications
  for select to authenticated using (user_id = auth.uid());
create policy notifications_update_own on public.notifications
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy notifications_delete_own on public.notifications
  for delete to authenticated using (user_id = auth.uid());

create policy push_tokens_own on public.push_tokens
  for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

-- reports: a rider sees only their own reports and cannot update status.
create policy reports_insert_own on public.reports
  for insert to authenticated with check (reporter_id = auth.uid());
create policy reports_select_own on public.reports
  for select to authenticated using (reporter_id = auth.uid());

-- =============================================================================
-- RPC FUNCTIONS exposed to authenticated clients
-- =============================================================================

-- Upsert my live position. Requires my explicit opt-in: show_on_map must be on.
-- (Also records the consent log entry.)
create or replace function public.update_my_location(
  p_lat double precision,
  p_lng double precision,
  p_accuracy_m double precision default null
) returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_show boolean;
begin
  if v_uid is null then
    raise exception 'AUTH_REQUIRED' using errcode = '28000';
  end if;
  if p_lat is null or p_lng is null
     or p_lat < -90 or p_lat > 90 or p_lng < -180 or p_lng > 180 then
    raise exception 'INVALID_COORDINATES' using errcode = '22023';
  end if;
  select show_on_map into v_show from public.privacy_settings where user_id = v_uid;
  if coalesce(v_show, false) is not true then
    raise exception 'LOCATION_SHARING_DISABLED' using errcode = '42501';
  end if;
  insert into public.live_locations (user_id, position, accuracy_m, updated_at)
  values (
    v_uid,
    st_setsrid(st_makepoint(p_lng, p_lat), 4326)::geography,
    least(greatest(coalesce(p_accuracy_m, 0), 0), 10000),
    now()
  )
  on conflict (user_id) do update
    set position = excluded.position,
        accuracy_m = excluded.accuracy_m,
        updated_at = now();
  insert into public.location_consents (user_id, scope, granted, changed_at)
  values (v_uid, 'share_location', true, now())
  on conflict (user_id, scope) do update set granted = true, changed_at = now();
end;
$$;

-- Stop sharing immediately: removes my live position and turns the opt-in off.
create or replace function public.stop_sharing_location()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'AUTH_REQUIRED' using errcode = '28000';
  end if;
  delete from public.live_locations where user_id = v_uid;
  update public.privacy_settings set show_on_map = false where user_id = v_uid;
  insert into public.location_consents (user_id, scope, granted, changed_at)
  values (v_uid, 'share_location', false, now())
  on conflict (user_id, scope) do update set granted = false, changed_at = now();
end;
$$;

-- Coarse positions of riders who opted in. Never returns exact coordinates and
-- never returns anything about homes. Rules:
--   * caller must have nearby search enabled and a live position;
--   * only riders with show_on_map = true are listed;
--   * riders inside the caller's home radius are excluded;
--   * riders whose own position falls inside their own home radius are excluded;
--   * coordinates are rounded to 2 decimals, distances to 250 m steps.
create or replace function public.nearby_riders(
  p_radius_m integer default 15000,
  p_limit integer default 50
) returns table (
  rider_id     uuid,
  name         text,
  username     text,
  city         text,
  bike         text,
  xp           integer,
  approx_lat   double precision,
  approx_lng   double precision,
  distance_m   double precision,
  coarse       boolean
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_pos geography(Point, 4326);
  v_nearby_enabled boolean;
  v_hide_radius integer;
  v_radius integer := least(greatest(coalesce(p_radius_m, 15000), 1000), 50000);
  v_limit integer := least(greatest(coalesce(p_limit, 50), 1), 100);
begin
  if v_uid is null then
    raise exception 'AUTH_REQUIRED' using errcode = '28000';
  end if;
  select ps.nearby_enabled, ps.hide_home_radius_m
    into v_nearby_enabled, v_hide_radius
    from public.privacy_settings ps
   where ps.user_id = v_uid;
  if not coalesce(v_nearby_enabled, false) then
    return;
  end if;
  select ll.position into v_pos
    from public.live_locations ll
   where ll.user_id = v_uid;
  if v_pos is null then
    return;
  end if;

  return query
  select
    p.user_id,
    p.name,
    p.username,
    p.city,
    p.bike,
    p.xp,
    round(st_y(ll.position::geometry)::numeric, 2)::double precision,
    round(st_x(ll.position::geometry)::numeric, 2)::double precision,
    round(st_distance(ll.position, v_pos) / 250.0) * 250.0,
    true
  from public.live_locations ll
  join public.privacy_settings op on op.user_id = ll.user_id
  join public.profiles p on p.user_id = ll.user_id
  where ll.user_id <> v_uid
    and op.show_on_map = true
    and st_dwithin(ll.position, v_pos, v_radius)
    -- caller's home must never be triangulated
    and not exists (
      select 1 from public.user_homes ch
       where ch.user_id = v_uid
         and st_dwithin(ll.position, ch.home, v_hide_radius)
    )
    -- a rider at their own home stays hidden
    and not exists (
      select 1 from public.user_homes oh
       where oh.user_id = ll.user_id
         and st_dwithin(ll.position, oh.home, op.hide_home_radius_m)
    )
  order by st_distance(ll.position, v_pos)
  limit v_limit;
end;
$$;

-- Store / update my home point. Data stays private under RLS; no RPC exposes it.
create or replace function public.set_my_home(
  p_lat double precision,
  p_lng double precision,
  p_label text default ''
) returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'AUTH_REQUIRED' using errcode = '28000';
  end if;
  if p_lat is null or p_lng is null
     or p_lat < -90 or p_lat > 90 or p_lng < -180 or p_lng > 180 then
    raise exception 'INVALID_COORDINATES' using errcode = '22023';
  end if;
  insert into public.user_homes (user_id, home, label, updated_at)
  values (
    v_uid,
    st_setsrid(st_makepoint(p_lng, p_lat), 4326)::geography,
    left(coalesce(p_label, ''), 60),
    now()
  )
  on conflict (user_id) do update
    set home = excluded.home, label = excluded.label, updated_at = now();
  insert into public.location_consents (user_id, scope, granted, changed_at)
  values (v_uid, 'home_storage', true, now())
  on conflict (user_id, scope) do update set granted = true, changed_at = now();
end;
$$;

create or replace function public.clear_my_home()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'AUTH_REQUIRED' using errcode = '28000';
  end if;
  delete from public.user_homes where user_id = v_uid;
  insert into public.location_consents (user_id, scope, granted, changed_at)
  values (v_uid, 'home_storage', false, now())
  on conflict (user_id, scope) do update set granted = false, changed_at = now();
end;
$$;

-- Masked representation of MY home (one decimal digit only, ≈ 11 km).
create or replace function public.masked_home()
returns text
language sql
stable
security definer
set search_path = public
as $$
  select case
    when h.home is null then null
    else round(st_y(h.home::geometry)::numeric, 1)::text || '••, '
         || round(st_x(h.home::geometry)::numeric, 1)::text || '••'
  end
  from public.user_homes h
  where h.user_id = auth.uid();
$$;

-- Submit a photo quest. The server re-checks BOTH conditions:
--   1) the rider explicitly confirmed a full stop;
--   2) the submitted position is inside the quest geofence.
-- Never trust a client-side "completed" flag.
create or replace function public.submit_photo_quest(
  p_quest_id uuid,
  p_lat double precision,
  p_lng double precision,
  p_photo_url text,
  p_stopped boolean
) returns table (
  submission_id uuid,
  distance_m    double precision,
  xp_awarded    integer
)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_quest public.quests%rowtype;
  v_pos geography(Point, 4326);
  v_dist double precision;
  v_sub uuid;
  v_awarded integer := 0;
begin
  if v_uid is null then
    raise exception 'AUTH_REQUIRED' using errcode = '28000';
  end if;
  select * into v_quest from public.quests q
   where q.id = p_quest_id and q.type = 'photo';
  if not found then
    raise exception 'QUEST_NOT_FOUND' using errcode = 'P0002';
  end if;
  if coalesce(p_stopped, false) is not true then
    raise exception 'STOP_CONFIRMATION_REQUIRED' using errcode = 'P0001';
  end if;
  if p_lat is null or p_lng is null
     or p_lat < -90 or p_lat > 90 or p_lng < -180 or p_lng > 180 then
    raise exception 'INVALID_COORDINATES' using errcode = '22023';
  end if;
  v_pos := st_setsrid(st_makepoint(p_lng, p_lat), 4326)::geography;
  v_dist := st_distance(v_pos, v_quest.position);
  if v_dist > v_quest.radius_m then
    raise exception 'OUT_OF_GEOFENCE' using errcode = 'P0001';
  end if;
  -- One accepted submission per rider and quest.
  if exists (
    select 1 from public.photo_quest_submissions s
     where s.quest_id = p_quest_id and s.user_id = v_uid and s.status = 'accepted'
  ) then
    raise exception 'QUEST_ALREADY_DONE' using errcode = 'P0001';
  end if;

  insert into public.photo_quest_submissions
    (quest_id, user_id, photo_url, position, distance_m, stopped_confirmed, status)
  values
    (p_quest_id, v_uid, p_photo_url, v_pos, v_dist, true, 'accepted')
  returning id into v_sub;

  insert into public.quest_progress (quest_id, user_id, progress, completed_at, claimed_at, updated_at)
  values (p_quest_id, v_uid, 1, now(), now(), now())
  on conflict (quest_id, user_id) do update
    set progress = 1,
        completed_at = coalesce(public.quest_progress.completed_at, now()),
        claimed_at = coalesce(public.quest_progress.claimed_at, now()),
        updated_at = now();

  if public.award_xp(v_uid, v_quest.xp, 'photo_quest', v_sub) then
    v_awarded := v_quest.xp;
  end if;

  return query select v_sub, v_dist, v_awarded;
end;
$$;

-- =============================================================================
-- Function privileges
-- =============================================================================
revoke all on function public.award_xp(uuid, integer, text, uuid) from public, anon, authenticated;
revoke all on function public.apply_xp_event() from public, anon, authenticated;
revoke all on function public.handle_new_user() from public, anon, authenticated;
revoke all on function public.posts_after_insert() from public, anon, authenticated;
revoke all on function public.comments_after_insert() from public, anon, authenticated;
revoke all on function public.bikes_after_insert() from public, anon, authenticated;
revoke all on function public.maintenance_after_update() from public, anon, authenticated;
revoke all on function public.trips_before_insert() from public, anon, authenticated;
revoke all on function public.trips_after_insert() from public, anon, authenticated;
revoke all on function public.messages_after_insert() from public, anon, authenticated;
revoke all on function public.is_chat_member(uuid) from public, anon;

revoke all on function public.update_my_location(double precision, double precision, double precision) from public, anon;
revoke all on function public.stop_sharing_location() from public, anon;
revoke all on function public.nearby_riders(integer, integer) from public, anon;
revoke all on function public.set_my_home(double precision, double precision, text) from public, anon;
revoke all on function public.clear_my_home() from public, anon;
revoke all on function public.masked_home() from public, anon;
revoke all on function public.submit_photo_quest(uuid, double precision, double precision, text, boolean) from public, anon;

grant execute on function public.update_my_location(double precision, double precision, double precision) to authenticated;
grant execute on function public.stop_sharing_location() to authenticated;
grant execute on function public.nearby_riders(integer, integer) to authenticated;
grant execute on function public.set_my_home(double precision, double precision, text) to authenticated;
grant execute on function public.clear_my_home() to authenticated;
grant execute on function public.masked_home() to authenticated;
grant execute on function public.submit_photo_quest(uuid, double precision, double precision, text, boolean) to authenticated;
grant execute on function public.is_chat_member(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- Storage buckets (Supabase only). Media uploads are user-scoped by folder.
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public)
values ('avatars', 'avatars', true), ('post-media', 'post-media', true), ('quest-photos', 'quest-photos', false)
on conflict (id) do nothing;

-- NOT INCLUDED YET (Phase 2 in ROADMAP.md):
--   * Realtime publication for messages/notifications (enable in dashboard or
--     `alter publication supabase_realtime add table public.messages;`)
--   * LiveKit token edge function (voice rooms stay is_live = false until then)
--   * Push dispatch worker (FCM / APNs)
--   * Club chat / group membership RPCs, moderation console policies
-- =============================================================================
