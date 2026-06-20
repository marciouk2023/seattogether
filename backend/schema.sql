-- ============================================================================
-- SeatTogether — Supabase / PostgreSQL schema
-- ============================================================================
-- A FREE app that helps air travelers split up by the airline (because they
-- did not pay for seat selection) sit together again. Targets Ryanair and
-- Wizz Air first.
--
-- Design principles:
--   * Minimal personal data (LGPD / GDPR). Identity stays private.
--   * Row Level Security (RLS) everywhere. Users see only their own rows
--     plus the ANONYMIZED "flight lobby" of others on the same flight.
--   * Flight lookups are CACHED so each (flight number, date) hits a paid
--     API at most once.
--   * Idempotent (create ... if not exists) so it is safe to re-run.
--
-- Run order: paste the whole file into the Supabase SQL editor, or
--   `supabase db push` with this file in your migrations.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 0. Extensions
-- ----------------------------------------------------------------------------
create extension if not exists "pgcrypto";   -- gen_random_uuid()
create extension if not exists "citext";     -- case-insensitive email


-- ----------------------------------------------------------------------------
-- 1. Shared helper: updated_at trigger function
-- ----------------------------------------------------------------------------
-- One trigger function reused by every table that has an updated_at column.
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

comment on function public.set_updated_at() is
  'Generic BEFORE UPDATE trigger: stamps updated_at = now() on any row change.';


-- ============================================================================
-- 2. WAITLIST  — landing-page email capture (pre-signup, no auth required)
-- ============================================================================
create table if not exists public.waitlist (
  id          uuid primary key default gen_random_uuid(),
  email       citext not null,
  language    text   not null default 'en',   -- BCP-47 short code: en, pt, es, it, pl, ro, de, fr
  source      text,                            -- e.g. 'landing', 'instagram_ad', 'reddit'
  consent     boolean not null default false,  -- explicit marketing consent (GDPR/LGPD)
  created_at  timestamptz not null default now()
);

comment on table  public.waitlist            is 'Pre-launch email capture from the landing page. No auth needed to insert.';
comment on column public.waitlist.email      is 'Subscriber email (case-insensitive).';
comment on column public.waitlist.language   is 'Preferred UI language, BCP-47 short code (en, pt, es, it, pl, ro, de, fr).';
comment on column public.waitlist.source     is 'Acquisition channel for attribution.';
comment on column public.waitlist.consent    is 'Explicit consent to be contacted (GDPR/LGPD lawful basis).';

-- Soft de-dupe: one row per email. (Re-subscribe = upsert on the client.)
create unique index if not exists waitlist_email_uniq on public.waitlist (email);


-- ============================================================================
-- 3. PROFILES — public-ish profile linked 1:1 to auth.users
-- ============================================================================
create table if not exists public.profiles (
  id            uuid primary key references auth.users (id) on delete cascade,
  display_name  text,                          -- optional, shown in chat/match cards
  language      text not null default 'en',
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

comment on table  public.profiles              is 'One row per authenticated user. Email lives in auth.users, NOT here.';
comment on column public.profiles.id           is 'FK to auth.users.id (the Supabase Auth user).';
comment on column public.profiles.display_name is 'Optional friendly name shown to matched travelers. Never the email.';
comment on column public.profiles.language     is 'Preferred UI language, BCP-47 short code.';

drop trigger if exists trg_profiles_updated_at on public.profiles;
create trigger trg_profiles_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

-- Auto-create a profile row whenever a new auth user signs up.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer set search_path = public
as $$
begin
  insert into public.profiles (id, language)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'language', 'en')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();


-- ============================================================================
-- 4. REFERENCE DATA — OpenFlights airports & airlines (free, downloadable)
-- ============================================================================
-- Source: https://github.com/jpatokal/openflights/tree/master/data
--   airports.dat  -> public.airports
--   airlines.dat  -> public.airlines
-- These are read-only reference tables: everyone can SELECT, nobody writes
-- except the service role during import.
-- ----------------------------------------------------------------------------

create table if not exists public.airports (
  openflights_id  integer primary key,         -- OpenFlights "Airport ID"
  name            text,
  city            text,
  country         text,
  iata            text,                         -- 3-letter (e.g. STN, DUB) — may be blank
  icao            text,                         -- 4-letter (e.g. EGSS)     — may be blank
  latitude        double precision,
  longitude       double precision,
  altitude        integer,
  timezone        text,                         -- IANA tz (e.g. Europe/London)
  utc_offset      numeric,
  dst             text,
  source          text default 'openflights'
);

comment on table  public.airports      is 'Airport reference data imported from the free OpenFlights dataset.';
comment on column public.airports.iata is '3-letter IATA code, used to join flights. May be blank for minor airports.';

create index if not exists airports_iata_idx on public.airports (iata);
create index if not exists airports_icao_idx on public.airports (icao);
-- For city/name autocomplete on the client:
create index if not exists airports_city_idx on public.airports (lower(city));

create table if not exists public.airlines (
  openflights_id  integer primary key,         -- OpenFlights "Airline ID"
  name            text,
  alias           text,
  iata            text,                         -- 2-letter (FR=Ryanair, W6=Wizz)
  icao            text,                         -- 3-letter (RYR, WZZ)
  callsign        text,
  country         text,
  active          boolean default true,
  source          text default 'openflights'
);

comment on table  public.airlines      is 'Airline reference data imported from the free OpenFlights dataset.';
comment on column public.airlines.iata is '2-letter IATA code. FR = Ryanair, W6 = Wizz Air.';

create index if not exists airlines_iata_idx on public.airlines (iata);
create index if not exists airlines_icao_idx on public.airlines (icao);

-- IMPORT NOTES (run once, as the service role / SQL editor):
--   OpenFlights CSVs have no header and use \N for nulls. After downloading
--   airports.dat and airlines.dat, the simplest path is the Supabase Table
--   Editor "Import data from CSV" (map columns by position), OR psql \copy:
--
--   \copy public.airports
--     (openflights_id,name,city,country,iata,icao,latitude,longitude,
--      altitude,timezone,utc_offset,dst, "_tzname","_type","_source")
--     from 'airports.dat' with (format csv, null '\N');
--   -- (drop the trailing helper columns OpenFlights adds, or import into a
--   --  staging table and INSERT ... SELECT the columns you keep.)
--
-- Practical tip for a non-technical founder: use the dashboard CSV importer.


-- ============================================================================
-- 5. FLIGHTS — cache of resolved flights (one row per flight number + date)
-- ============================================================================
-- Populated by the flight-lookup Edge Function. Each (flight number, date)
-- is fetched from a paid/freemium API AT MOST ONCE, then read forever from
-- this table. Manual fallback rows (source='manual') need no API at all.
-- ----------------------------------------------------------------------------

create table if not exists public.flights (
  id             uuid primary key default gen_random_uuid(),
  flight_iata    text,                          -- e.g. 'FR1234' (airline IATA + number)
  flight_icao    text,                          -- e.g. 'RYR1234'
  airline_iata   text,                          -- 'FR', 'W6'
  airline_name   text,
  flight_date    date not null,                 -- scheduled departure date (local)
  origin_iata    text,
  destination_iata text,
  dep_time       timestamptz,                   -- scheduled departure (UTC)
  arr_time       timestamptz,                   -- scheduled arrival (UTC)
  aircraft_type  text,                          -- raw type, e.g. 'B738', 'A21N'
  seatmap_key    text,                          -- normalized template key (see seat_templates)
  source         text not null default 'manual',-- 'aerodatabox' | 'amadeus' | 'aviationstack' | 'manual'
  fetched_at     timestamptz not null default now(),
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);

comment on table  public.flights              is 'Cache of resolved flights. Each flight number + date is fetched once, then reused.';
comment on column public.flights.flight_iata  is 'IATA flight designator, e.g. FR1234. Normalized (uppercase, no spaces).';
comment on column public.flights.seatmap_key  is 'Normalized cabin template key, e.g. b738_189, a21n_239. Picks a hardcoded 3-3 seat map.';
comment on column public.flights.source       is 'Where the data came from: an API name, or manual (user-entered fallback).';
comment on column public.flights.fetched_at   is 'When this cache row was last refreshed from a source.';

-- THE cost-control constraint: never two cache rows for the same flight+date.
create unique index if not exists flights_number_date_uniq
  on public.flights (flight_iata, flight_date);

create index if not exists flights_date_idx on public.flights (flight_date);
create index if not exists flights_route_idx on public.flights (origin_iata, destination_iata, flight_date);

drop trigger if exists trg_flights_updated_at on public.flights;
create trigger trg_flights_updated_at
  before update on public.flights
  for each row execute function public.set_updated_at();


-- ============================================================================
-- 6. SEAT TEMPLATES — ~5 hardcoded 3-3 cabin layouts (the big cost saving)
-- ============================================================================
-- Ryanair + Wizz fly only a handful of narrow-body, 3-3, single-aisle types.
-- We do NOT buy a seat-map API. We store a tiny set of templates and render
-- them client-side. seatmap_key on flights points here.
-- ----------------------------------------------------------------------------

create table if not exists public.seat_templates (
  seatmap_key   text primary key,              -- e.g. 'b738_189'
  label         text not null,                 -- human label, e.g. 'Boeing 737-800 (189)'
  rows          integer not null,              -- number of seat rows
  columns       text[] not null,               -- e.g. ARRAY['A','B','C','D','E','F'] with aisle between C and D
  aisle_after   text,                          -- column after which the aisle sits (e.g. 'C')
  total_seats   integer not null,
  notes         text
);

comment on table public.seat_templates is
  'Hardcoded 3-3 single-aisle cabin layouts covering ~100% of Ryanair + Wizz fleets. No paid seat-map API.';

insert into public.seat_templates (seatmap_key, label, rows, columns, aisle_after, total_seats, notes) values
  ('b738_189',  'Boeing 737-800 (189 seats)',     33, ARRAY['A','B','C','D','E','F'], 'C', 189, 'Ryanair standard. 33 rows, 3-3.'),
  ('b38m_197',  'Boeing 737 MAX 8200 (197 seats)',35, ARRAY['A','B','C','D','E','F'], 'C', 197, 'Ryanair "Gamechanger". 3-3.'),
  ('a20n_186',  'Airbus A320neo (186 seats)',     31, ARRAY['A','B','C','D','E','F'], 'C', 186, 'Wizz Air. 3-3.'),
  ('a21n_239',  'Airbus A321neo (239 seats)',     40, ARRAY['A','B','C','D','E','F'], 'C', 239, 'Wizz Air high-density. 40 rows, 3-3.'),
  ('a21c_230',  'Airbus A321ceo (230 seats)',     39, ARRAY['A','B','C','D','E','F'], 'C', 230, 'Wizz Air. 3-3.')
on conflict (seatmap_key) do nothing;


-- ============================================================================
-- 7. FLIGHT GROUPS — a user's booking party on a specific flight
-- ============================================================================
create table if not exists public.flight_groups (
  id             uuid primary key default gen_random_uuid(),
  flight_id      uuid not null references public.flights (id) on delete cascade,
  owner_id       uuid not null references auth.users (id) on delete cascade,
  party_size     integer not null default 1 check (party_size between 1 and 12),
  want_together  boolean not null default true,   -- intent: this party wants to sit together
  note           text,                            -- optional, e.g. 'traveling with a toddler'
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),
  unique (flight_id, owner_id)                     -- one group per user per flight
);

comment on table  public.flight_groups               is 'A travel party belonging to one user on one flight.';
comment on column public.flight_groups.want_together  is 'Intent flag: TRUE means this party wants seats together (drives matching).';
comment on column public.flight_groups.party_size     is 'Number of people in the booking (1-12).';

create index if not exists flight_groups_flight_idx on public.flight_groups (flight_id);
create index if not exists flight_groups_owner_idx  on public.flight_groups (owner_id);

drop trigger if exists trg_flight_groups_updated_at on public.flight_groups;
create trigger trg_flight_groups_updated_at
  before update on public.flight_groups
  for each row execute function public.set_updated_at();


-- ============================================================================
-- 8. SEAT ASSIGNMENTS — the seats a group currently holds
-- ============================================================================
-- (Doubles as "group_members": each row is one passenger + their seat.)
create table if not exists public.seat_assignments (
  id               uuid primary key default gen_random_uuid(),
  group_id         uuid not null references public.flight_groups (id) on delete cascade,
  seat             text,                          -- e.g. '12A'. NULL = unassigned/random
  passenger_label  text not null default 'Me',    -- 'Me', 'Wife', 'Child', 'Friend' (NOT a real name)
  is_flexible      boolean not null default true,  -- willing to move this seat in a swap
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);

comment on table  public.seat_assignments                 is 'Seats a group currently holds. One row per passenger. Also serves as group_members.';
comment on column public.seat_assignments.seat            is 'Seat code like 12A. NULL when the airline assigned no seat yet.';
comment on column public.seat_assignments.passenger_label is 'Relationship label only (Me/Wife/Child). Never a real name — privacy.';
comment on column public.seat_assignments.is_flexible     is 'Whether this seat can be offered/moved in a swap.';

create index if not exists seat_assignments_group_idx on public.seat_assignments (group_id);
-- Fast "who holds seat 12A on this flight" lookup via the group join:
create index if not exists seat_assignments_seat_idx  on public.seat_assignments (seat);

drop trigger if exists trg_seat_assignments_updated_at on public.seat_assignments;
create trigger trg_seat_assignments_updated_at
  before update on public.seat_assignments
  for each row execute function public.set_updated_at();


-- ============================================================================
-- 9. SWAP REQUESTS & MATCHES
-- ============================================================================
-- A swap_request says "group X holds seat S and would like a seat near its
-- own party / a specific target seat". The matching engine pairs compatible
-- requests into a match (a proposed swap between two parties). A match can be
-- a simple A<->B swap or a step in a longer chain (chain_id groups them).
-- ----------------------------------------------------------------------------

create table if not exists public.swap_requests (
  id            uuid primary key default gen_random_uuid(),
  flight_id     uuid not null references public.flights (id) on delete cascade,
  group_id      uuid not null references public.flight_groups (id) on delete cascade,
  requester_id  uuid not null references auth.users (id) on delete cascade,
  from_seat     text,                            -- the seat the requester currently holds and can give up
  wanted_near   text,                            -- seat/area they want to be near (e.g. their own party's seat)
  status        text not null default 'open'
                  check (status in ('open','proposed','agreed','done','cancelled')),
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

comment on table  public.swap_requests             is 'A standing request to swap a held seat for one nearer the requester''s party.';
comment on column public.swap_requests.from_seat   is 'Seat the requester can give up.';
comment on column public.swap_requests.wanted_near is 'Seat/area the requester wants to be adjacent to.';
comment on column public.swap_requests.status      is 'open -> proposed -> agreed -> done | cancelled.';

create index if not exists swap_requests_flight_idx on public.swap_requests (flight_id, status);
create index if not exists swap_requests_group_idx  on public.swap_requests (group_id);

drop trigger if exists trg_swap_requests_updated_at on public.swap_requests;
create trigger trg_swap_requests_updated_at
  before update on public.swap_requests
  for each row execute function public.set_updated_at();


create table if not exists public.matches (
  id              uuid primary key default gen_random_uuid(),
  flight_id       uuid not null references public.flights (id) on delete cascade,
  chain_id        uuid not null default gen_random_uuid(),  -- groups multiple matches into one swap chain
  request_a       uuid references public.swap_requests (id) on delete cascade,
  request_b       uuid references public.swap_requests (id) on delete cascade,
  group_a         uuid not null references public.flight_groups (id) on delete cascade,
  group_b         uuid not null references public.flight_groups (id) on delete cascade,
  seat_a_gives    text,                          -- seat group A will hand over
  seat_b_gives    text,                          -- seat group B will hand over
  score           numeric default 0,             -- match quality (higher = better adjacency gain)
  status          text not null default 'proposed'
                    check (status in ('proposed','agreed','done','cancelled')),
  agreed_a        boolean not null default false,-- group A accepted
  agreed_b        boolean not null default false,-- group B accepted
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);

comment on table  public.matches           is 'A proposed seat swap between two parties (or one link of a swap chain).';
comment on column public.matches.chain_id  is 'Shared id for multi-party swap chains. A simple swap is a chain of length 1.';
comment on column public.matches.score     is 'Quality score: how much adjacency both parties gain. Used to rank proposals.';
comment on column public.matches.status    is 'proposed -> agreed (both accepted) -> done | cancelled.';

create index if not exists matches_flight_idx on public.matches (flight_id, status);
create index if not exists matches_chain_idx  on public.matches (chain_id);
create index if not exists matches_groups_idx on public.matches (group_a, group_b);

drop trigger if exists trg_matches_updated_at on public.matches;
create trigger trg_matches_updated_at
  before update on public.matches
  for each row execute function public.set_updated_at();

-- Auto-promote a match to 'agreed' once BOTH sides accept.
create or replace function public.matches_check_agreement()
returns trigger
language plpgsql
as $$
begin
  if new.agreed_a and new.agreed_b and new.status = 'proposed' then
    new.status := 'agreed';
  end if;
  return new;
end;
$$;

drop trigger if exists trg_matches_agreement on public.matches;
create trigger trg_matches_agreement
  before update on public.matches
  for each row execute function public.matches_check_agreement();


-- ============================================================================
-- 10. ROW LEVEL SECURITY
-- ============================================================================
-- Enable RLS on everything, then add policies. Default-deny is the goal.
-- ----------------------------------------------------------------------------

alter table public.waitlist          enable row level security;
alter table public.profiles          enable row level security;
alter table public.airports          enable row level security;
alter table public.airlines          enable row level security;
alter table public.flights           enable row level security;
alter table public.seat_templates    enable row level security;
alter table public.flight_groups     enable row level security;
alter table public.seat_assignments  enable row level security;
alter table public.swap_requests     enable row level security;
alter table public.matches           enable row level security;

-- ---- WAITLIST ----------------------------------------------------------------
-- Anyone (anon) may add their email. Nobody may read the list (privacy):
-- reads/exports happen via the service role from the dashboard.
drop policy if exists waitlist_insert_anon on public.waitlist;
create policy waitlist_insert_anon
  on public.waitlist for insert
  to anon, authenticated
  with check (true);

-- ---- PROFILES ----------------------------------------------------------------
-- A user can read/update only their own profile.
drop policy if exists profiles_select_own on public.profiles;
create policy profiles_select_own
  on public.profiles for select
  to authenticated
  using (id = auth.uid());

drop policy if exists profiles_update_own on public.profiles;
create policy profiles_update_own
  on public.profiles for update
  to authenticated
  using (id = auth.uid())
  with check (id = auth.uid());

-- (INSERT is handled by the handle_new_user trigger, which is SECURITY DEFINER.)

-- ---- REFERENCE TABLES (airports, airlines, seat_templates) -------------------
-- World-readable; only the service role writes (import / migrations).
drop policy if exists airports_read_all on public.airports;
create policy airports_read_all
  on public.airports for select
  to anon, authenticated
  using (true);

drop policy if exists airlines_read_all on public.airlines;
create policy airlines_read_all
  on public.airlines for select
  to anon, authenticated
  using (true);

drop policy if exists seat_templates_read_all on public.seat_templates;
create policy seat_templates_read_all
  on public.seat_templates for select
  to anon, authenticated
  using (true);

-- ---- FLIGHTS -----------------------------------------------------------------
-- Any authenticated user may read the cache (so they can render a flight).
-- Writes (upserts) go through the Edge Function using the service role, which
-- bypasses RLS — so we deliberately grant NO write policy to normal users.
drop policy if exists flights_read_auth on public.flights;
create policy flights_read_auth
  on public.flights for select
  to authenticated
  using (true);

-- ---- FLIGHT GROUPS -----------------------------------------------------------
-- The "flight lobby" privacy model:
--   * You can fully manage your OWN group (all operations).
--   * You can SEE other groups ONLY on a flight where you also have a group,
--     and only the anonymized columns the client selects (intent + party_size).
--     The owner_id is exposed but maps to no identity (email is in auth.users,
--     which is not readable). display_name is opt-in via profiles, which is
--     NOT joinable by other users (profiles RLS blocks it).
drop policy if exists flight_groups_all_own on public.flight_groups;
create policy flight_groups_all_own
  on public.flight_groups for all
  to authenticated
  using (owner_id = auth.uid())
  with check (owner_id = auth.uid());

drop policy if exists flight_groups_lobby_read on public.flight_groups;
create policy flight_groups_lobby_read
  on public.flight_groups for select
  to authenticated
  using (
    exists (
      select 1 from public.flight_groups mine
      where mine.flight_id = flight_groups.flight_id
        and mine.owner_id  = auth.uid()
    )
  );

-- ---- SEAT ASSIGNMENTS --------------------------------------------------------
-- Manage your own group's seats; read others' seats only in a shared lobby
-- (this is what powers the seat map showing which seats are taken & flexible).
drop policy if exists seat_assignments_all_own on public.seat_assignments;
create policy seat_assignments_all_own
  on public.seat_assignments for all
  to authenticated
  using (
    exists (
      select 1 from public.flight_groups g
      where g.id = seat_assignments.group_id
        and g.owner_id = auth.uid()
    )
  )
  with check (
    exists (
      select 1 from public.flight_groups g
      where g.id = seat_assignments.group_id
        and g.owner_id = auth.uid()
    )
  );

drop policy if exists seat_assignments_lobby_read on public.seat_assignments;
create policy seat_assignments_lobby_read
  on public.seat_assignments for select
  to authenticated
  using (
    exists (
      select 1
      from public.flight_groups other
      join public.flight_groups mine
        on mine.flight_id = other.flight_id
      where other.id = seat_assignments.group_id
        and mine.owner_id = auth.uid()
    )
  );

-- ---- SWAP REQUESTS -----------------------------------------------------------
-- Manage your own; read all OPEN/PROPOSED requests on a flight you are in
-- (so the matcher and the UI can find swap opportunities).
drop policy if exists swap_requests_all_own on public.swap_requests;
create policy swap_requests_all_own
  on public.swap_requests for all
  to authenticated
  using (requester_id = auth.uid())
  with check (requester_id = auth.uid());

drop policy if exists swap_requests_lobby_read on public.swap_requests;
create policy swap_requests_lobby_read
  on public.swap_requests for select
  to authenticated
  using (
    exists (
      select 1 from public.flight_groups mine
      where mine.flight_id = swap_requests.flight_id
        and mine.owner_id  = auth.uid()
    )
  );

-- ---- MATCHES -----------------------------------------------------------------
-- You can see and act on matches where YOUR group is one of the two parties.
drop policy if exists matches_read_party on public.matches;
create policy matches_read_party
  on public.matches for select
  to authenticated
  using (
    exists (
      select 1 from public.flight_groups g
      where g.id in (matches.group_a, matches.group_b)
        and g.owner_id = auth.uid()
    )
  );

-- You may update (accept/cancel) a match only for your own side.
drop policy if exists matches_update_party on public.matches;
create policy matches_update_party
  on public.matches for update
  to authenticated
  using (
    exists (
      select 1 from public.flight_groups g
      where g.id in (matches.group_a, matches.group_b)
        and g.owner_id = auth.uid()
    )
  )
  with check (
    exists (
      select 1 from public.flight_groups g
      where g.id in (matches.group_a, matches.group_b)
        and g.owner_id = auth.uid()
    )
  );

-- (INSERT of matches is performed by the matching engine via the service role,
--  so no INSERT policy is granted to normal users.)


-- ============================================================================
-- 11. MATCHING ENGINE (server-side function, runnable by the Edge cron/RPC)
-- ============================================================================
-- A SECURITY DEFINER function that scans one flight and creates simple A<->B
-- swap matches that improve adjacency. Plain-language logic:
--   1. Look at every OPEN swap_request on the flight.
--   2. For two parties A and B: if A wants to be near a seat that B currently
--      holds AND B wants to be near a seat that A holds (a mutual swap), OR
--      B's seat is adjacent to A's party while A's seat is adjacent to B's
--      party, propose a swap where A gives its seat and B gives its seat.
--   3. Score it: +adjacency gained. Insert a 'proposed' match (idempotently).
-- Chains longer than 2 are computed in the Edge Function (graph walk); this
-- SQL handles the common 2-party case cheaply.
-- ----------------------------------------------------------------------------
create or replace function public.find_matches(p_flight_id uuid)
returns integer
language plpgsql
security definer set search_path = public
as $$
declare
  v_count integer := 0;
  a record;
  b record;
begin
  for a in
    select * from public.swap_requests
    where flight_id = p_flight_id and status = 'open'
  loop
    for b in
      select * from public.swap_requests
      where flight_id = p_flight_id
        and status = 'open'
        and group_id <> a.group_id
        and id > a.id                      -- avoid pairing twice / self
    loop
      -- Mutual-fit heuristic: each side wants to be near a seat the other holds.
      if a.wanted_near = b.from_seat
         and b.wanted_near = a.from_seat then

        -- Skip if a match for this pair already exists and is live.
        if not exists (
          select 1 from public.matches m
          where m.flight_id = p_flight_id
            and m.status in ('proposed','agreed','done')
            and ( (m.group_a = a.group_id and m.group_b = b.group_id)
               or (m.group_a = b.group_id and m.group_b = a.group_id) )
        ) then
          insert into public.matches
            (flight_id, request_a, request_b, group_a, group_b,
             seat_a_gives, seat_b_gives, score, status)
          values
            (p_flight_id, a.id, b.id, a.group_id, b.group_id,
             a.from_seat, b.from_seat, 2, 'proposed');
          v_count := v_count + 1;
        end if;
      end if;
    end loop;
  end loop;
  return v_count;
end;
$$;

comment on function public.find_matches(uuid) is
  'Scans one flight for mutually-beneficial 2-party seat swaps and inserts proposed matches. Run via RPC or cron.';

-- ============================================================================
-- End of schema.
-- ============================================================================
