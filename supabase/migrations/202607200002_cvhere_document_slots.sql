-- Add one durable CV slot and one temporary résumé slot per account without
-- rewriting existing CV rows. Existing rows remain document_kind = 'cv'.

alter table public.published_cvs
  add column if not exists document_kind text not null default 'cv',
  add column if not exists expires_at timestamptz;

alter table public.published_cvs
  drop constraint if exists published_cvs_user_id_key,
  drop constraint if exists published_cvs_username_key,
  drop constraint if exists published_cvs_storage_path,
  drop constraint if exists published_cvs_file_size,
  drop constraint if exists published_cvs_published_timestamp;

alter table public.published_cvs
  add constraint published_cvs_document_kind
    check (document_kind in ('cv', 'resume')),
  add constraint published_cvs_user_kind_unique
    unique (user_id, document_kind),
  add constraint published_cvs_username_kind_unique
    unique (username, document_kind),
  add constraint published_cvs_storage_path
    check (
      (
        document_kind = 'cv'
        and (
          storage_path = user_id::text || '/current.pdf'
          or storage_path ~ (
            '^' || user_id::text ||
            '/versions/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-' ||
            '[0-9a-f]{4}-[0-9a-f]{12}\.pdf$'
          )
        )
      )
      or storage_path ~ (
        '^' || user_id::text || '/' || document_kind ||
        '/versions/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-' ||
        '[0-9a-f]{4}-[0-9a-f]{12}\.pdf$'
      )
    ),
  add constraint published_cvs_file_size
    check (
      file_size >= 1
      and (
        (document_kind = 'cv' and file_size <= 10485760)
        or (document_kind = 'resume' and file_size <= 5242880)
      )
    ),
  add constraint published_cvs_publication_window
    check (
      (
        not is_published
        and published_at is null
        and expires_at is null
      )
      or (
        is_published
        and published_at is not null
        and (
          (document_kind = 'cv' and expires_at is null)
          or (
            document_kind = 'resume'
            and expires_at is not null
            and expires_at > published_at
            and expires_at <= published_at + interval '30 days'
          )
        )
      )
    );

create index if not exists published_cvs_owner_kind_idx
  on public.published_cvs (user_id, document_kind);
create index if not exists published_cvs_public_kind_username_idx
  on public.published_cvs (document_kind, username)
  where is_published;

update storage.buckets
set file_size_limit = 10485760
where id = 'cv-pdfs';

create or replace function public.set_document_publication(
  p_published_cv_id uuid,
  p_is_published boolean
)
returns public.published_cvs
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := auth.uid();
  updated_document public.published_cvs;
begin
  if caller_id is null then
    raise exception 'authentication_required' using errcode = '42501';
  end if;

  update public.published_cvs document
  set
    is_published = p_is_published,
    published_at = case
      when p_is_published
        and document.document_kind = 'resume'
        then now()
      when p_is_published
        then coalesce(document.published_at, now())
      else null
    end,
    expires_at = case
      when p_is_published
        and document.document_kind = 'resume'
        then now() + interval '30 days'
      else null
    end
  where document.id = p_published_cv_id
    and document.user_id = caller_id
    and (
      not p_is_published
      or (
        document.scan_status in ('likely_resume', 'uncertain')
        and exists (
          select 1
          from public.profiles profile
          where profile.user_id = caller_id
            and profile.is_active
        )
      )
    )
  returning document.* into updated_document;

  if not found then
    raise exception 'document_not_publishable_or_not_found'
      using errcode = 'P0002';
  end if;

  return updated_document;
end;
$$;

create or replace function public.commit_document_upload_internal(
  p_user_id uuid,
  p_document_kind text,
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
  updated_document public.published_cvs;
  maximum_bytes bigint;
begin
  if p_user_id is null then
    raise exception 'user_id_required' using errcode = '22023';
  end if;
  if p_document_kind not in ('cv', 'resume') then
    raise exception 'invalid_document_kind' using errcode = '22023';
  end if;

  maximum_bytes := case
    when p_document_kind = 'cv' then 10485760
    else 5242880
  end;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(
      p_user_id::text || ':' || p_document_kind,
      0
    )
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
    '^' || p_user_id::text || '/' || p_document_kind ||
    '/versions/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-' ||
    '[0-9a-f]{4}-[0-9a-f]{12}\.pdf$'
  ) then
    raise exception 'invalid_storage_path' using errcode = '22023';
  end if;

  if char_length(btrim(p_original_filename)) not between 1 and 255
    or lower(right(btrim(p_original_filename), 4)) <> '.pdf'
    or btrim(p_original_filename) ~ E'[\r\n]'
    or p_file_size not between 5 and maximum_bytes
    or p_page_count not between 1 and 10
    or p_scan_status not in (
      'likely_resume', 'uncertain', 'unlikely_resume',
      'manual_review_requested'
    ) then
    raise exception 'invalid_document_metadata' using errcode = '22023';
  end if;

  select document.storage_path
  into previous_storage_path
  from public.published_cvs document
  where document.user_id = p_user_id
    and document.document_kind = p_document_kind
  for update;

  insert into public.published_cvs (
    user_id,
    username,
    document_kind,
    storage_path,
    original_filename,
    file_size,
    page_count,
    scan_status,
    is_published,
    published_at,
    expires_at,
    updated_at
  )
  values (
    p_user_id,
    normalized_username,
    p_document_kind,
    p_storage_path,
    btrim(p_original_filename),
    p_file_size,
    p_page_count,
    p_scan_status,
    false,
    null,
    null,
    now()
  )
  on conflict (user_id, document_kind) do update
  set
    username = excluded.username,
    storage_path = excluded.storage_path,
    original_filename = excluded.original_filename,
    file_size = excluded.file_size,
    page_count = excluded.page_count,
    scan_status = excluded.scan_status,
    is_published = false,
    published_at = null,
    expires_at = null,
    updated_at = now()
  returning * into updated_document;

  return jsonb_build_object(
    'published_cv_id', updated_document.id,
    'username', updated_document.username::text,
    'document_kind', updated_document.document_kind,
    'storage_path', updated_document.storage_path,
    'previous_storage_path', previous_storage_path,
    'original_filename', updated_document.original_filename,
    'file_size', updated_document.file_size,
    'page_count', updated_document.page_count,
    'scan_status', updated_document.scan_status,
    'is_published', updated_document.is_published,
    'updated_at', updated_document.updated_at,
    'expires_at', updated_document.expires_at
  );
end;
$$;

create or replace function public.begin_document_delete_internal(
  p_user_id uuid,
  p_document_kind text
)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  selected_storage_path text;
begin
  if p_user_id is null or p_document_kind not in ('cv', 'resume') then
    raise exception 'invalid_document_delete' using errcode = '22023';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(
      p_user_id::text || ':' || p_document_kind,
      0
    )
  );

  select document.storage_path
  into selected_storage_path
  from public.published_cvs document
  where document.user_id = p_user_id
    and document.document_kind = p_document_kind
  for update;

  update public.published_cvs document
  set
    is_published = false,
    published_at = null,
    expires_at = null
  where document.user_id = p_user_id
    and document.document_kind = p_document_kind;

  return selected_storage_path;
end;
$$;

create or replace function public.finish_document_delete_internal(
  p_user_id uuid,
  p_document_kind text,
  p_storage_path text
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_user_id is null
    or p_document_kind not in ('cv', 'resume')
    or p_storage_path is null then
    return false;
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(
      p_user_id::text || ':' || p_document_kind,
      0
    )
  );

  delete from public.published_cvs document
  where document.user_id = p_user_id
    and document.document_kind = p_document_kind
    and document.storage_path = p_storage_path;

  return found;
end;
$$;

create or replace function public.resolve_published_document_internal(
  p_username text,
  p_document_kind text
)
returns table (
  published_cv_id uuid,
  owner_id uuid,
  resolved_username text,
  document_kind text,
  display_name text,
  professional_title text,
  storage_path text,
  original_filename text,
  file_size bigint,
  page_count integer,
  scan_status text,
  updated_at timestamptz,
  expires_at timestamptz
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    document.id,
    document.user_id,
    document.username::text,
    document.document_kind,
    profile.display_name,
    profile.professional_title,
    document.storage_path,
    document.original_filename,
    document.file_size,
    document.page_count,
    document.scan_status,
    document.updated_at,
    document.expires_at
  from public.published_cvs document
  join public.profiles profile on profile.user_id = document.user_id
  where document.username = lower(btrim(p_username))
    and document.document_kind = p_document_kind
    and document.is_published
    and (
      document.expires_at is null
      or document.expires_at > now()
    )
    and profile.is_active
  limit 1;
$$;

create or replace function public.submit_public_report_internal(
  p_username text,
  p_document_kind text,
  p_reason text,
  p_details text,
  p_reporter_fingerprint_hash text
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  target_document public.published_cvs;
  report_id uuid;
begin
  if p_document_kind not in ('cv', 'resume') then
    raise exception 'invalid_document_kind' using errcode = '22023';
  end if;
  if p_reason not in (
    'not_a_cv', 'adult_or_explicit', 'malware_or_suspicious',
    'impersonation', 'harassment_or_hateful',
    'copyright_or_privacy', 'other'
  ) then
    raise exception 'invalid_report_reason' using errcode = '22023';
  end if;
  if p_reporter_fingerprint_hash !~ '^[a-f0-9]{64}$' then
    raise exception 'invalid_reporter_fingerprint' using errcode = '22023';
  end if;
  if char_length(coalesce(p_details, '')) > 2000 then
    raise exception 'report_details_too_long' using errcode = '22001';
  end if;

  select document.* into target_document
  from public.published_cvs document
  join public.profiles profile on profile.user_id = document.user_id
  where document.username = lower(btrim(p_username))
    and document.document_kind = p_document_kind
    and document.is_published
    and (
      document.expires_at is null
      or document.expires_at > now()
    )
    and profile.is_active
  limit 1;

  if not found then
    raise exception 'published_cv_not_found' using errcode = 'P0002';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(
      target_document.id::text || ':' || p_reporter_fingerprint_hash,
      0
    )
  );

  if exists (
    select 1
    from public.reports report
    where report.published_cv_id = target_document.id
      and report.reporter_fingerprint_hash = p_reporter_fingerprint_hash
      and report.created_at > now() - interval '10 minutes'
  ) then
    raise exception 'duplicate_report' using errcode = '23505';
  end if;

  insert into public.reports (
    published_cv_id,
    username,
    reason,
    details,
    reporter_fingerprint_hash
  )
  values (
    target_document.id,
    target_document.username,
    p_reason,
    nullif(btrim(p_details), ''),
    p_reporter_fingerprint_hash
  )
  returning id into report_id;

  return report_id;
end;
$$;

create or replace function public.record_public_cv_view_internal(
  p_username text,
  p_document_kind text,
  p_country_code text,
  p_source text,
  p_device_category text,
  p_anonymous_visitor_hash text,
  p_tracking_code text,
  p_is_bot boolean,
  p_viewer_user_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  target_document public.published_cvs;
  tracking_id uuid;
  effective_source text := p_source;
  dedupe_interval interval;
begin
  if p_document_kind not in ('cv', 'resume') then
    return jsonb_build_object('recorded', false, 'reason', 'not_found');
  end if;

  select document.* into target_document
  from public.published_cvs document
  join public.profiles profile on profile.user_id = document.user_id
  where document.username = lower(btrim(p_username))
    and document.document_kind = p_document_kind
    and document.is_published
    and (
      document.expires_at is null
      or document.expires_at > now()
    )
    and profile.is_active
  limit 1;

  if not found then
    return jsonb_build_object('recorded', false, 'reason', 'not_found');
  end if;
  if p_viewer_user_id is not null
    and p_viewer_user_id = target_document.user_id then
    return jsonb_build_object('recorded', false, 'reason', 'owner');
  end if;
  if p_anonymous_visitor_hash !~ '^[a-f0-9]{64}$' then
    raise exception 'invalid_visitor_hash' using errcode = '22023';
  end if;
  if p_country_code is not null and p_country_code !~ '^[A-Z]{2}$' then
    raise exception 'invalid_country_code' using errcode = '22023';
  end if;
  if p_source not in (
    'linkedin', 'whatsapp', 'email', 'facebook', 'messenger',
    'x_twitter', 'direct', 'cvhere', 'tracked_application_link',
    'other_referral'
  ) then
    raise exception 'invalid_source' using errcode = '22023';
  end if;
  if p_device_category not in (
    'mobile', 'tablet', 'desktop', 'unknown'
  ) then
    raise exception 'invalid_device_category' using errcode = '22023';
  end if;

  if p_tracking_code is not null then
    select link.id into tracking_id
    from public.tracking_links link
    where link.code = lower(p_tracking_code)
      and link.published_cv_id = target_document.id
      and link.owner_id = target_document.user_id
      and link.is_enabled
    limit 1;
    if tracking_id is not null then
      effective_source := 'tracked_application_link';
    end if;
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(
      target_document.id::text || ':' || p_anonymous_visitor_hash || ':'
        || coalesce(tracking_id::text, '-'),
      0
    )
  );

  dedupe_interval := case
    when p_is_bot then interval '1 hour'
    else interval '10 minutes'
  end;

  if exists (
    select 1
    from public.cv_view_events event
    where event.published_cv_id = target_document.id
      and event.anonymous_visitor_hash = p_anonymous_visitor_hash
      and event.tracking_link_id is not distinct from tracking_id
      and event.is_bot = p_is_bot
      and event.viewed_at > now() - dedupe_interval
  ) then
    return jsonb_build_object('recorded', false, 'reason', 'duplicate');
  end if;

  insert into public.cv_view_events (
    published_cv_id,
    owner_id,
    country_code,
    source,
    device_category,
    anonymous_visitor_hash,
    tracking_link_id,
    is_bot
  )
  values (
    target_document.id,
    target_document.user_id,
    p_country_code,
    effective_source,
    p_device_category,
    p_anonymous_visitor_hash,
    tracking_id,
    p_is_bot
  );

  if p_is_bot then
    return jsonb_build_object('recorded', false, 'reason', 'bot');
  end if;
  return jsonb_build_object('recorded', true, 'reason', 'counted');
end;
$$;

revoke all on function public.set_document_publication(uuid, boolean)
  from public, anon;
grant execute on function public.set_document_publication(uuid, boolean)
  to authenticated;

revoke all on function public.commit_document_upload_internal(
  uuid, text, text, text, bigint, integer, text
) from public, anon, authenticated;
revoke all on function public.begin_document_delete_internal(uuid, text)
  from public, anon, authenticated;
revoke all on function public.finish_document_delete_internal(
  uuid, text, text
) from public, anon, authenticated;
revoke all on function public.resolve_published_document_internal(text, text)
  from public, anon, authenticated;
revoke all on function public.submit_public_report_internal(
  text, text, text, text, text
) from public, anon, authenticated;
revoke all on function public.record_public_cv_view_internal(
  text, text, text, text, text, text, text, boolean, uuid
) from public, anon, authenticated;

grant execute on function public.commit_document_upload_internal(
  uuid, text, text, text, bigint, integer, text
) to service_role;
grant execute on function public.begin_document_delete_internal(uuid, text)
  to service_role;
grant execute on function public.finish_document_delete_internal(
  uuid, text, text
) to service_role;
grant execute on function public.resolve_published_document_internal(
  text, text
) to service_role;
grant execute on function public.submit_public_report_internal(
  text, text, text, text, text
) to service_role;
grant execute on function public.record_public_cv_view_internal(
  text, text, text, text, text, text, text, boolean, uuid
) to service_role;

comment on column public.published_cvs.document_kind is
  'One cv and one temporary resume slot are allowed per owner.';
comment on column public.published_cvs.expires_at is
  'Null for CVs; temporary resume publication expires after 30 days.';
