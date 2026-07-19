-- CVHere 1.1 server-authoritative uploads, crash-safe replacement, and
-- durable account deletion requests.

do $$
declare
  collisions text;
begin
  select string_agg(profile.username::text, ', ' order by profile.username)
  into collisions
  from public.profiles profile
  where profile.username::text in (
    'blog', 'demo', 'legal', 'mail', 'moderation', 'privacy', 'register',
    'security', 'status', 'terms'
  );

  if collisions is not null then
    raise exception
      'reserved_username_collision_requires_manual_resolution: %',
      collisions;
  end if;
end;
$$;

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
      'admin', 'api', 'app', 'assets', 'auth', 'billing', 'blog', 'cvhere',
      'demo', 'help', 'host', 'legal', 'login', 'mail', 'moderation',
      'privacy', 'profile', 'register', 'report', 'security', 'settings',
      'signup', 'status', 'support', 'templates', 'terms', 'www'
    );
$$;

alter table public.profiles
  drop constraint profiles_username_valid;
alter table public.profiles
  add constraint profiles_username_valid
  check (private.is_valid_username(username::text));

create table private.account_deletion_requests (
  user_id uuid primary key references auth.users(id) on delete cascade,
  requested_at timestamptz not null default now()
);

revoke all on private.account_deletion_requests
  from public, anon, authenticated;

create or replace function public.claim_username(
  p_username text,
  p_display_name text default null,
  p_professional_title text default null
)
returns public.profiles
language plpgsql
security definer
set search_path = ''
as $$
declare
  normalized_username text := lower(btrim(p_username));
  caller_id uuid := auth.uid();
  claimed_profile public.profiles;
begin
  if caller_id is null then
    raise exception 'authentication_required' using errcode = '42501';
  end if;

  if exists (
    select 1
    from private.account_deletion_requests request
    where request.user_id = caller_id
  ) then
    raise exception 'account_deletion_pending' using errcode = '42501';
  end if;

  if exists (
    select 1
    from public.profiles profile
    where profile.user_id = caller_id
      and not profile.is_active
  ) then
    raise exception 'account_inactive' using errcode = '42501';
  end if;

  if not private.is_valid_username(normalized_username) then
    raise exception 'invalid_or_reserved_username' using errcode = '22023';
  end if;

  insert into public.profiles (
    user_id,
    username,
    display_name,
    professional_title,
    is_active,
    deletion_requested_at
  )
  values (
    caller_id,
    normalized_username,
    nullif(btrim(p_display_name), ''),
    nullif(btrim(p_professional_title), ''),
    true,
    null
  )
  on conflict (user_id) do update
  set
    username = excluded.username,
    display_name = coalesce(excluded.display_name, public.profiles.display_name),
    professional_title = coalesce(
      excluded.professional_title,
      public.profiles.professional_title
    )
  returning * into claimed_profile;

  return claimed_profile;
exception
  when unique_violation then
    raise exception 'username_taken' using errcode = '23505';
end;
$$;

create or replace function public.request_account_deletion()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := auth.uid();
begin
  if caller_id is null then
    raise exception 'authentication_required' using errcode = '42501';
  end if;

  insert into private.account_deletion_requests (user_id)
  values (caller_id)
  on conflict (user_id) do nothing;

  update public.profiles
  set
    is_active = false,
    deletion_requested_at = coalesce(deletion_requested_at, now())
  where user_id = caller_id;

  update public.published_cvs
  set
    is_published = false,
    published_at = null
  where user_id = caller_id;
end;
$$;

alter table public.published_cvs
  drop constraint published_cvs_storage_path;
alter table public.published_cvs
  add constraint published_cvs_storage_path
  check (
    storage_path = user_id::text || '/current.pdf'
    or storage_path ~ (
      '^' || user_id::text ||
      '/versions/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-' ||
      '[0-9a-f]{4}-[0-9a-f]{12}\.pdf$'
    )
  );

create or replace function public.commit_cv_upload_internal(
  p_user_id uuid,
  p_storage_path text,
  p_original_filename text,
  p_file_size bigint,
  p_page_count integer,
  p_scan_status text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  normalized_username text;
  previous_storage_path text;
  updated_cv public.published_cvs;
begin
  if p_user_id is null then
    raise exception 'user_id_required' using errcode = '22023';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(p_user_id::text, 0)
  );

  select profile.username::text
  into normalized_username
  from public.profiles profile
  where profile.user_id = p_user_id
    and profile.is_active
    and not exists (
      select 1
      from private.account_deletion_requests request
      where request.user_id = p_user_id
    );

  if normalized_username is null then
    raise exception 'active_profile_not_found' using errcode = 'P0002';
  end if;

  if p_storage_path !~ (
    '^' || p_user_id::text ||
    '/versions/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-' ||
    '[0-9a-f]{4}-[0-9a-f]{12}\.pdf$'
  ) then
    raise exception 'invalid_storage_path' using errcode = '22023';
  end if;

  if char_length(btrim(p_original_filename)) not between 1 and 255
    or lower(right(btrim(p_original_filename), 4)) <> '.pdf'
    or btrim(p_original_filename) ~ E'[\r\n]'
    or p_file_size not between 5 and 5242880
    or p_page_count not between 1 and 10
    or p_scan_status not in (
      'likely_resume', 'uncertain', 'unlikely_resume',
      'manual_review_requested'
    ) then
    raise exception 'invalid_cv_metadata' using errcode = '22023';
  end if;

  select cv.storage_path
  into previous_storage_path
  from public.published_cvs cv
  where cv.user_id = p_user_id
  for update;

  insert into public.published_cvs (
    user_id,
    username,
    storage_path,
    original_filename,
    file_size,
    page_count,
    scan_status,
    is_published,
    published_at,
    updated_at
  )
  values (
    p_user_id,
    normalized_username,
    p_storage_path,
    btrim(p_original_filename),
    p_file_size,
    p_page_count,
    p_scan_status,
    false,
    null,
    now()
  )
  on conflict (user_id) do update
  set
    username = excluded.username,
    storage_path = excluded.storage_path,
    original_filename = excluded.original_filename,
    file_size = excluded.file_size,
    page_count = excluded.page_count,
    scan_status = excluded.scan_status,
    is_published = false,
    published_at = null,
    updated_at = now()
  returning * into updated_cv;

  return jsonb_build_object(
    'published_cv_id', updated_cv.id,
    'username', updated_cv.username::text,
    'storage_path', updated_cv.storage_path,
    'previous_storage_path', previous_storage_path,
    'original_filename', updated_cv.original_filename,
    'file_size', updated_cv.file_size,
    'page_count', updated_cv.page_count,
    'scan_status', updated_cv.scan_status,
    'is_published', updated_cv.is_published,
    'updated_at', updated_cv.updated_at
  );
end;
$$;

create or replace function public.begin_cv_delete_internal(
  p_user_id uuid
)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  selected_storage_path text;
begin
  if p_user_id is null then
    raise exception 'user_id_required' using errcode = '22023';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(p_user_id::text, 0)
  );

  select cv.storage_path
  into selected_storage_path
  from public.published_cvs cv
  where cv.user_id = p_user_id
  for update;

  update public.published_cvs cv
  set
    is_published = false,
    published_at = null
  where cv.user_id = p_user_id;

  return selected_storage_path;
end;
$$;

create or replace function public.finish_cv_delete_internal(
  p_user_id uuid,
  p_storage_path text
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_user_id is null or p_storage_path is null then
    return false;
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(p_user_id::text, 0)
  );

  delete from public.published_cvs cv
  where cv.user_id = p_user_id
    and cv.storage_path = p_storage_path;

  return found;
end;
$$;

drop policy if exists cv_pdfs_select_own on storage.objects;
drop policy if exists cv_pdfs_insert_own on storage.objects;
drop policy if exists cv_pdfs_update_own on storage.objects;
drop policy if exists cv_pdfs_delete_own on storage.objects;

create policy cv_pdfs_select_current_owner_version
on storage.objects for select
to authenticated
using (
  bucket_id = 'cv-pdfs'
  and exists (
    select 1
    from public.published_cvs cv
    where cv.user_id = (select auth.uid())
      and cv.storage_path = storage.objects.name
  )
);

revoke insert, update on public.profiles from authenticated;
revoke delete on public.published_cvs from authenticated;
revoke execute on function public.upsert_cv_metadata(
  text, text, bigint, integer, text
) from authenticated;
revoke execute on function public.request_cv_manual_review(uuid)
  from authenticated;

revoke all on function public.commit_cv_upload_internal(
  uuid, text, text, bigint, integer, text
) from public, anon, authenticated;
revoke all on function public.begin_cv_delete_internal(uuid)
  from public, anon, authenticated;
revoke all on function public.finish_cv_delete_internal(uuid, text)
  from public, anon, authenticated;

grant execute on function public.commit_cv_upload_internal(
  uuid, text, text, bigint, integer, text
) to service_role;
grant execute on function public.begin_cv_delete_internal(uuid)
  to service_role;
grant execute on function public.finish_cv_delete_internal(uuid, text)
  to service_role;

create extension if not exists pg_cron;

select cron.schedule(
  'cvhere-retention-daily',
  '17 3 * * *',
  'select public.rollup_and_purge_cv_view_events_internal(90);'
);

comment on function public.commit_cv_upload_internal(
  uuid, text, text, bigint, integer, text
) is
  'Service-role-only atomic metadata switch after server PDF validation.';
comment on table private.account_deletion_requests is
  'Durable owner deletion requests; no client may clear this table directly.';
