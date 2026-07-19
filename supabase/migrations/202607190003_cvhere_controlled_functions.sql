-- CVHere 1.1 controlled mutation/resolution functions. Public Edge Functions
-- use service_role server-side; that credential must never enter Flutter.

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
    ),
    is_active = true,
    deletion_requested_at = null
  returning * into claimed_profile;

  return claimed_profile;
exception
  when unique_violation then
    raise exception 'username_taken' using errcode = '23505';
end;
$$;

create or replace function public.is_username_available(
  p_username text
)
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  normalized_username text := lower(btrim(p_username));
  caller_id uuid := auth.uid();
begin
  if caller_id is null then
    raise exception 'authentication_required' using errcode = '42501';
  end if;

  if not private.is_valid_username(normalized_username) then
    return false;
  end if;

  return not exists (
    select 1
    from public.profiles profile
    where profile.username = normalized_username
      and profile.user_id <> caller_id
  );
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

  update public.profiles
  set
    is_active = false,
    deletion_requested_at = now()
  where user_id = caller_id;

  update public.published_cvs
  set
    is_published = false,
    published_at = null
  where user_id = caller_id;
end;
$$;

create or replace function public.upsert_cv_metadata(
  p_username text,
  p_original_filename text,
  p_file_size bigint,
  p_page_count integer,
  p_scan_status text
)
returns public.published_cvs
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := auth.uid();
  normalized_username text := lower(btrim(p_username));
  updated_cv public.published_cvs;
begin
  if caller_id is null then
    raise exception 'authentication_required' using errcode = '42501';
  end if;

  if not exists (
    select 1
    from public.profiles profile
    where profile.user_id = caller_id
      and profile.username = normalized_username
      and profile.is_active
  ) then
    raise exception 'active_profile_not_found' using errcode = 'P0002';
  end if;

  if char_length(btrim(p_original_filename)) not between 1 and 255
    or lower(right(btrim(p_original_filename), 4)) <> '.pdf'
    or p_file_size not between 5 and 5242880
    or p_page_count not between 1 and 10
    or p_scan_status not in (
      'likely_resume', 'uncertain', 'unlikely_resume',
      'manual_review_requested'
    ) then
    raise exception 'invalid_cv_metadata' using errcode = '22023';
  end if;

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
    caller_id,
    normalized_username,
    caller_id::text || '/current.pdf',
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

  return updated_cv;
end;
$$;

create or replace function public.request_cv_manual_review(
  p_published_cv_id uuid
)
returns public.published_cvs
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := auth.uid();
  updated_cv public.published_cvs;
begin
  if caller_id is null then
    raise exception 'authentication_required' using errcode = '42501';
  end if;

  update public.published_cvs cv
  set
    scan_status = 'manual_review_requested',
    is_published = false,
    published_at = null,
    updated_at = now()
  where cv.id = p_published_cv_id
    and cv.user_id = caller_id
    and cv.scan_status = 'unlikely_resume'
  returning cv.* into updated_cv;

  if not found then
    raise exception 'cv_not_reviewable_or_not_found' using errcode = 'P0002';
  end if;

  return updated_cv;
end;
$$;

create or replace function public.set_cv_publication(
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
  updated_cv public.published_cvs;
begin
  if caller_id is null then
    raise exception 'authentication_required' using errcode = '42501';
  end if;

  update public.published_cvs cv
  set
    is_published = p_is_published,
    published_at = case
      when p_is_published then coalesce(cv.published_at, now())
      else null
    end
  where cv.id = p_published_cv_id
    and cv.user_id = caller_id
    and (
      not p_is_published
      or (
        cv.scan_status in ('likely_resume', 'uncertain')
        and exists (
          select 1
          from public.profiles profile
          where profile.user_id = caller_id
            and profile.is_active
        )
      )
    )
  returning cv.* into updated_cv;

  if not found then
    raise exception 'cv_not_publishable_or_not_found' using errcode = 'P0002';
  end if;

  return updated_cv;
end;
$$;

create or replace function public.create_tracking_link(
  p_published_cv_id uuid,
  p_private_label text,
  p_company text default null,
  p_job_title text default null
)
returns public.tracking_links
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := auth.uid();
  generated_code text;
  created_link public.tracking_links;
begin
  if caller_id is null then
    raise exception 'authentication_required' using errcode = '42501';
  end if;

  if char_length(btrim(p_private_label)) not between 1 and 120 then
    raise exception 'invalid_private_label' using errcode = '22023';
  end if;

  if not exists (
    select 1
    from public.published_cvs cv
    where cv.id = p_published_cv_id
      and cv.user_id = caller_id
  ) then
    raise exception 'published_cv_not_found' using errcode = 'P0002';
  end if;

  loop
    generated_code := encode(extensions.gen_random_bytes(12), 'hex');
    begin
      insert into public.tracking_links (
        owner_id,
        published_cv_id,
        private_label,
        company,
        job_title,
        code
      )
      values (
        caller_id,
        p_published_cv_id,
        btrim(p_private_label),
        nullif(btrim(p_company), ''),
        nullif(btrim(p_job_title), ''),
        generated_code
      )
      returning * into created_link;
      return created_link;
    exception
      when unique_violation then
        -- A 96-bit collision is vanishingly unlikely, but retry atomically.
    end;
  end loop;
end;
$$;

create or replace function public.resolve_published_cv_internal(
  p_username text
)
returns table (
  published_cv_id uuid,
  owner_id uuid,
  resolved_username text,
  display_name text,
  professional_title text,
  storage_path text,
  original_filename text,
  file_size bigint,
  page_count integer,
  scan_status text,
  updated_at timestamptz
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    cv.id,
    cv.user_id,
    cv.username::text,
    p.display_name,
    p.professional_title,
    cv.storage_path,
    cv.original_filename,
    cv.file_size,
    cv.page_count,
    cv.scan_status,
    cv.updated_at
  from public.published_cvs cv
  join public.profiles p on p.user_id = cv.user_id
  where cv.username = lower(btrim(p_username))
    and cv.is_published
    and p.is_active
  limit 1;
$$;

create or replace function public.consume_public_rate_limit_internal(
  p_action text,
  p_fingerprint_hash text,
  p_window_seconds integer,
  p_max_hits integer
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  allowed boolean;
begin
  if p_action !~ '^[a-z_]{2,40}$'
    or p_fingerprint_hash !~ '^[a-f0-9]{64}$'
    or p_window_seconds not between 1 and 86400
    or p_max_hits not between 1 and 1000 then
    raise exception 'invalid_rate_limit_input' using errcode = '22023';
  end if;

  insert into private.public_request_limits (
    action,
    fingerprint_hash,
    window_started_at,
    hit_count
  )
  values (p_action, p_fingerprint_hash, now(), 1)
  on conflict (action, fingerprint_hash) do update
  set
    window_started_at = case
      when private.public_request_limits.window_started_at
        <= now() - make_interval(secs => p_window_seconds)
      then now()
      else private.public_request_limits.window_started_at
    end,
    hit_count = case
      when private.public_request_limits.window_started_at
        <= now() - make_interval(secs => p_window_seconds)
      then 1
      else private.public_request_limits.hit_count + 1
    end
  returning hit_count <= p_max_hits into allowed;

  return allowed;
end;
$$;

create or replace function public.submit_public_report_internal(
  p_username text,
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
  target_cv public.published_cvs;
  report_id uuid;
begin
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

  select cv.* into target_cv
  from public.published_cvs cv
  join public.profiles p on p.user_id = cv.user_id
  where cv.username = lower(btrim(p_username))
    and cv.is_published
    and p.is_active
  limit 1;

  if not found then
    raise exception 'published_cv_not_found' using errcode = 'P0002';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(
      target_cv.id::text || ':' || p_reporter_fingerprint_hash,
      0
    )
  );

  if exists (
    select 1
    from public.reports r
    where r.published_cv_id = target_cv.id
      and r.reporter_fingerprint_hash = p_reporter_fingerprint_hash
      and r.created_at > now() - interval '10 minutes'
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
    target_cv.id,
    target_cv.username,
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
  target_cv public.published_cvs;
  tracking_id uuid;
  effective_source text := p_source;
  dedupe_interval interval;
begin
  select cv.* into target_cv
  from public.published_cvs cv
  join public.profiles p on p.user_id = cv.user_id
  where cv.username = lower(btrim(p_username))
    and cv.is_published
    and p.is_active
  limit 1;

  if not found then
    return jsonb_build_object('recorded', false, 'reason', 'not_found');
  end if;

  if p_viewer_user_id is not null
    and p_viewer_user_id = target_cv.user_id then
    return jsonb_build_object('recorded', false, 'reason', 'owner');
  end if;

  if p_anonymous_visitor_hash !~ '^[a-f0-9]{64}$' then
    raise exception 'invalid_visitor_hash' using errcode = '22023';
  end if;

  if p_country_code is not null
    and p_country_code !~ '^[A-Z]{2}$' then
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
      and link.published_cv_id = target_cv.id
      and link.owner_id = target_cv.user_id
      and link.is_enabled
    limit 1;

    if tracking_id is not null then
      effective_source := 'tracked_application_link';
    end if;
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(
      target_cv.id::text || ':' || p_anonymous_visitor_hash || ':'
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
    where event.published_cv_id = target_cv.id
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
    target_cv.id,
    target_cv.user_id,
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

create or replace function public.get_cv_view_insights(
  p_published_cv_id uuid,
  p_days integer default 7
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  caller_id uuid := auth.uid();
  selected_days integer;
  result jsonb;
begin
  if caller_id is null then
    raise exception 'authentication_required' using errcode = '42501';
  end if;

  if not exists (
    select 1
    from public.published_cvs cv
    where cv.id = p_published_cv_id
      and cv.user_id = caller_id
  ) then
    raise exception 'published_cv_not_found' using errcode = 'P0002';
  end if;

  if p_days not in (7, 30, 90) then
    raise exception 'days_must_be_7_30_or_90' using errcode = '22023';
  end if;
  selected_days := p_days;

  select jsonb_build_object(
    'rangeDays', selected_days,
    'totalViews',
      (
        select count(*)
        from public.cv_view_events event
        where event.published_cv_id = p_published_cv_id
          and not event.is_bot
      ) + coalesce(
        (
          select sum(daily.total_views)
          from public.cv_view_daily_aggregates daily
          where daily.published_cv_id = p_published_cv_id
        ),
        0
      ),
    'uniqueVisitors',
      (
        select count(distinct event.anonymous_visitor_hash)
        from public.cv_view_events event
        where event.published_cv_id = p_published_cv_id
          and not event.is_bot
      ) + coalesce(
        (
          select sum(daily.unique_visitors)
          from public.cv_view_daily_aggregates daily
          where daily.published_cv_id = p_published_cv_id
        ),
        0
      ),
    'viewsToday', (
      select count(*)
      from public.cv_view_events event
      where event.published_cv_id = p_published_cv_id
        and not event.is_bot
        and event.viewed_at >= current_date
    ),
    'viewsInRange', (
      select count(*)
      from public.cv_view_events event
      where event.published_cv_id = p_published_cv_id
        and not event.is_bot
        and event.viewed_at >= now() - make_interval(days => selected_days)
    ),
    'lastViewedAt', (
      select max(event.viewed_at)
      from public.cv_view_events event
      where event.published_cv_id = p_published_cv_id
        and not event.is_bot
    ),
    'topCountries', coalesce((
      select jsonb_agg(
        jsonb_build_object('country', ranked.country, 'views', ranked.views)
        order by ranked.views desc, ranked.country
      )
      from (
        select
          coalesce(event.country_code, 'Unknown') as country,
          count(*) as views
        from public.cv_view_events event
        where event.published_cv_id = p_published_cv_id
          and not event.is_bot
          and event.viewed_at >= now()
            - make_interval(days => selected_days)
        group by coalesce(event.country_code, 'Unknown')
        order by views desc
        limit 8
      ) ranked
    ), '[]'::jsonb),
    'topSources', coalesce((
      select jsonb_agg(
        jsonb_build_object('source', ranked.source, 'views', ranked.views)
        order by ranked.views desc, ranked.source
      )
      from (
        select event.source, count(*) as views
        from public.cv_view_events event
        where event.published_cv_id = p_published_cv_id
          and not event.is_bot
          and event.viewed_at >= now()
            - make_interval(days => selected_days)
        group by event.source
        order by views desc
        limit 8
      ) ranked
    ), '[]'::jsonb),
    'recentActivity', coalesce((
      select jsonb_agg(
        jsonb_build_object(
          'viewedAt', recent.viewed_at,
          'country', coalesce(recent.country_code, 'Unknown'),
          'source', recent.source,
          'deviceCategory', recent.device_category,
          'trackingLinkId', recent.tracking_link_id
        )
        order by recent.viewed_at desc
      )
      from (
        select
          event.viewed_at,
          event.country_code,
          event.source,
          event.device_category,
          event.tracking_link_id
        from public.cv_view_events event
        where event.published_cv_id = p_published_cv_id
          and not event.is_bot
        order by event.viewed_at desc
        limit 30
      ) recent
    ), '[]'::jsonb),
    'trackingLinks', coalesce((
      select jsonb_agg(
        jsonb_build_object(
          'id', link.id,
          'privateLabel', link.private_label,
          'company', link.company,
          'jobTitle', link.job_title,
          'code', link.code,
          'isEnabled', link.is_enabled,
          'createdAt', link.created_at,
          'views', (
            select count(*)
            from public.cv_view_events event
            where event.tracking_link_id = link.id
              and not event.is_bot
              and event.viewed_at >= now()
                - make_interval(days => selected_days)
          ),
          'uniqueVisitors', (
            select count(distinct event.anonymous_visitor_hash)
            from public.cv_view_events event
            where event.tracking_link_id = link.id
              and not event.is_bot
              and event.viewed_at >= now()
                - make_interval(days => selected_days)
          ),
          'lastViewedAt', (
            select max(event.viewed_at)
            from public.cv_view_events event
            where event.tracking_link_id = link.id
              and not event.is_bot
          )
        )
        order by link.created_at desc
      )
      from public.tracking_links link
      where link.published_cv_id = p_published_cv_id
        and link.owner_id = caller_id
    ), '[]'::jsonb)
  ) into result;

  return result;
end;
$$;

create or replace function public.rollup_and_purge_cv_view_events_internal(
  p_retention_days integer default 90
)
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  cutoff_date date;
  deleted_count bigint;
begin
  if p_retention_days not between 30 and 365 then
    raise exception 'retention_days_out_of_range' using errcode = '22023';
  end if;
  cutoff_date := current_date - p_retention_days;

  insert into public.cv_view_daily_aggregates (
    published_cv_id,
    owner_id,
    view_date,
    total_views,
    unique_visitors
  )
  select
    event.published_cv_id,
    event.owner_id,
    event.viewed_at::date,
    count(*),
    count(distinct event.anonymous_visitor_hash)
  from public.cv_view_events event
  where event.viewed_at < cutoff_date
    and not event.is_bot
  group by event.published_cv_id, event.owner_id, event.viewed_at::date
  on conflict (published_cv_id, view_date) do update
  set
    total_views = excluded.total_views,
    unique_visitors = excluded.unique_visitors;

  delete from public.cv_view_events
  where viewed_at < cutoff_date;
  get diagnostics deleted_count = row_count;

  delete from private.public_request_limits
  where window_started_at < now() - interval '2 days';

  return deleted_count;
end;
$$;

revoke all on function public.claim_username(text, text, text)
  from public, anon;
revoke all on function public.is_username_available(text)
  from public, anon;
revoke all on function public.request_account_deletion()
  from public, anon;
revoke all on function public.upsert_cv_metadata(
  text, text, bigint, integer, text
) from public, anon;
revoke all on function public.request_cv_manual_review(uuid)
  from public, anon;
revoke all on function public.set_cv_publication(uuid, boolean)
  from public, anon;
revoke all on function public.create_tracking_link(uuid, text, text, text)
  from public, anon;
revoke all on function public.get_cv_view_insights(uuid, integer)
  from public, anon;

grant execute on function public.claim_username(text, text, text)
  to authenticated;
grant execute on function public.is_username_available(text)
  to authenticated;
grant execute on function public.request_account_deletion()
  to authenticated;
grant execute on function public.upsert_cv_metadata(
  text, text, bigint, integer, text
) to authenticated;
grant execute on function public.request_cv_manual_review(uuid)
  to authenticated;
grant execute on function public.set_cv_publication(uuid, boolean)
  to authenticated;

revoke insert, update on public.published_cvs from authenticated;
grant execute on function public.create_tracking_link(uuid, text, text, text)
  to authenticated;
grant execute on function public.get_cv_view_insights(uuid, integer)
  to authenticated;

revoke all on function public.resolve_published_cv_internal(text)
  from public, anon, authenticated;
revoke all on function public.consume_public_rate_limit_internal(
  text, text, integer, integer
) from public, anon, authenticated;
revoke all on function public.submit_public_report_internal(
  text, text, text, text
) from public, anon, authenticated;
revoke all on function public.record_public_cv_view_internal(
  text, text, text, text, text, text, boolean, uuid
) from public, anon, authenticated;
revoke all on function public.rollup_and_purge_cv_view_events_internal(integer)
  from public, anon, authenticated;

grant execute on function public.resolve_published_cv_internal(text)
  to service_role;
grant execute on function public.consume_public_rate_limit_internal(
  text, text, integer, integer
) to service_role;
grant execute on function public.submit_public_report_internal(
  text, text, text, text
) to service_role;
grant execute on function public.record_public_cv_view_internal(
  text, text, text, text, text, text, boolean, uuid
) to service_role;
grant execute on function public.rollup_and_purge_cv_view_events_internal(integer)
  to service_role;

comment on function public.record_public_cv_view_internal(
  text, text, text, text, text, text, boolean, uuid
) is
  'Service-role-only CV view ingestion with owner exclusion and refresh dedupe.';
comment on table public.cv_view_events is
  'Private raw analytics; no raw IP or extracted CV text is stored.';
