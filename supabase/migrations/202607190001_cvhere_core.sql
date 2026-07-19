-- CVHere 1.1 core schema. Apply with the Supabase CLI; never run this from
-- the Flutter client.

create extension if not exists citext with schema extensions;
create extension if not exists pgcrypto with schema extensions;

create schema if not exists private;
revoke all on schema private from public, anon, authenticated;

create or replace function private.is_valid_username(candidate text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select
    candidate = lower(btrim(candidate))
    and char_length(candidate) between 3 and 30
    and candidate ~ '^[a-z0-9](?:[a-z0-9-]{1,28}[a-z0-9])$'
    and candidate not in (
      'admin', 'api', 'app', 'assets', 'auth', 'billing', 'cvhere', 'help',
      'host', 'login', 'profile', 'report', 'settings', 'signup', 'support',
      'templates', 'www'
    );
$$;

create or replace function private.touch_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create table public.profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  username extensions.citext not null,
  display_name text,
  professional_title text,
  is_active boolean not null default true,
  deletion_requested_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint profiles_username_canonical
    check (username::text = lower(btrim(username::text))),
  constraint profiles_username_valid
    check (private.is_valid_username(username::text)),
  constraint profiles_username_unique unique (username),
  constraint profiles_display_name_length
    check (display_name is null or char_length(display_name) <= 120),
  constraint profiles_professional_title_length
    check (professional_title is null or char_length(professional_title) <= 160)
);

create table public.published_cvs (
  id uuid primary key default extensions.gen_random_uuid(),
  user_id uuid not null unique references auth.users(id) on delete cascade,
  username extensions.citext not null unique,
  storage_path text not null,
  original_filename text not null,
  file_size bigint not null,
  page_count integer not null,
  scan_status text not null,
  is_published boolean not null default false,
  published_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint published_cvs_profile_username_fkey
    foreign key (username) references public.profiles(username)
    on update cascade on delete cascade,
  constraint published_cvs_storage_path
    check (storage_path = user_id::text || '/current.pdf'),
  constraint published_cvs_pdf_filename
    check (
      char_length(original_filename) between 1 and 255
      and lower(right(original_filename, 4)) = '.pdf'
      and original_filename !~ E'[\\r\\n]'
    ),
  constraint published_cvs_file_size
    check (file_size between 1 and 5242880),
  constraint published_cvs_page_count
    check (page_count between 1 and 10),
  constraint published_cvs_scan_status
    check (
      scan_status in (
        'likely_resume', 'uncertain', 'unlikely_resume',
        'manual_review_requested', 'failed'
      )
    ),
  constraint published_cvs_publishable_scan
    check (
      not is_published
      or scan_status in ('likely_resume', 'uncertain')
    ),
  constraint published_cvs_published_timestamp
    check (
      (is_published and published_at is not null)
      or (not is_published and published_at is null)
    )
);

create table public.reports (
  id uuid primary key default extensions.gen_random_uuid(),
  published_cv_id uuid not null
    references public.published_cvs(id) on delete cascade,
  username extensions.citext not null,
  reason text not null,
  details text,
  reporter_fingerprint_hash text not null,
  created_at timestamptz not null default now(),
  status text not null default 'open',
  constraint reports_reason
    check (
      reason in (
        'not_a_cv', 'adult_or_explicit', 'malware_or_suspicious',
        'impersonation', 'harassment_or_hateful',
        'copyright_or_privacy', 'other'
      )
    ),
  constraint reports_details_length
    check (details is null or char_length(details) <= 2000),
  constraint reports_status
    check (status in ('open', 'reviewing', 'resolved', 'dismissed')),
  constraint reports_fingerprint_format
    check (reporter_fingerprint_hash ~ '^[a-f0-9]{64}$')
);

create table public.tracking_links (
  id uuid primary key default extensions.gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  published_cv_id uuid not null
    references public.published_cvs(id) on delete cascade,
  private_label text not null,
  company text,
  job_title text,
  code text not null unique,
  is_enabled boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint tracking_links_label_length
    check (char_length(private_label) between 1 and 120),
  constraint tracking_links_company_length
    check (company is null or char_length(company) <= 120),
  constraint tracking_links_job_title_length
    check (job_title is null or char_length(job_title) <= 160),
  constraint tracking_links_code_format
    check (code ~ '^[a-f0-9]{24}$')
);

create table public.cv_view_events (
  id uuid primary key default extensions.gen_random_uuid(),
  published_cv_id uuid not null
    references public.published_cvs(id) on delete cascade,
  owner_id uuid not null references auth.users(id) on delete cascade,
  viewed_at timestamptz not null default now(),
  country_code text,
  source text not null,
  device_category text not null,
  anonymous_visitor_hash text not null,
  tracking_link_id uuid references public.tracking_links(id) on delete set null,
  is_bot boolean not null default false,
  constraint cv_view_events_country
    check (country_code is null or country_code ~ '^[A-Z]{2}$'),
  constraint cv_view_events_source
    check (
      source in (
        'linkedin', 'whatsapp', 'email', 'facebook', 'messenger',
        'x_twitter', 'direct', 'cvhere', 'tracked_application_link',
        'other_referral'
      )
    ),
  constraint cv_view_events_device
    check (device_category in ('mobile', 'tablet', 'desktop', 'unknown')),
  constraint cv_view_events_visitor_hash
    check (anonymous_visitor_hash ~ '^[a-f0-9]{64}$')
);

-- Raw events are intentionally time-limited. This table preserves daily totals
-- after old event detail is rolled up and purged.
create table public.cv_view_daily_aggregates (
  published_cv_id uuid not null
    references public.published_cvs(id) on delete cascade,
  owner_id uuid not null references auth.users(id) on delete cascade,
  view_date date not null,
  total_views bigint not null,
  unique_visitors bigint not null,
  primary key (published_cv_id, view_date)
);

create table private.public_request_limits (
  action text not null,
  fingerprint_hash text not null,
  window_started_at timestamptz not null,
  hit_count integer not null,
  primary key (action, fingerprint_hash)
);

create index published_cvs_public_username_idx
  on public.published_cvs (username)
  where is_published;
create index reports_cv_created_idx
  on public.reports (published_cv_id, created_at desc);
create index reports_fingerprint_created_idx
  on public.reports (reporter_fingerprint_hash, created_at desc);
create index tracking_links_owner_idx
  on public.tracking_links (owner_id, created_at desc);
create index tracking_links_cv_idx
  on public.tracking_links (published_cv_id, is_enabled);
create index cv_view_events_owner_time_idx
  on public.cv_view_events (owner_id, viewed_at desc)
  where not is_bot;
create index cv_view_events_cv_time_idx
  on public.cv_view_events (published_cv_id, viewed_at desc)
  where not is_bot;
create index cv_view_events_visitor_time_idx
  on public.cv_view_events (
    published_cv_id, anonymous_visitor_hash, viewed_at desc
  )
  where not is_bot;
create index cv_view_events_tracking_time_idx
  on public.cv_view_events (tracking_link_id, viewed_at desc)
  where tracking_link_id is not null and not is_bot;

create trigger profiles_touch_updated_at
before update on public.profiles
for each row execute function private.touch_updated_at();

create trigger published_cvs_touch_updated_at
before update on public.published_cvs
for each row execute function private.touch_updated_at();

create trigger tracking_links_touch_updated_at
before update on public.tracking_links
for each row execute function private.touch_updated_at();
