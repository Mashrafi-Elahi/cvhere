-- Run with `supabase test db` after applying migrations locally.

begin;

create extension if not exists pgtap with schema extensions;
select plan(27);

insert into auth.users (
  instance_id,
  id,
  aud,
  role,
  email,
  encrypted_password,
  email_confirmed_at,
  raw_app_meta_data,
  raw_user_meta_data,
  created_at,
  updated_at
)
values
  (
    '00000000-0000-0000-0000-000000000000',
    '10000000-0000-4000-8000-000000000001',
    'authenticated',
    'authenticated',
    'owner-contract@example.invalid',
    '',
    now(),
    '{}'::jsonb,
    '{}'::jsonb,
    now(),
    now()
  ),
  (
    '00000000-0000-0000-0000-000000000000',
    '10000000-0000-4000-8000-000000000002',
    'authenticated',
    'authenticated',
    'other-contract@example.invalid',
    '',
    now(),
    '{}'::jsonb,
    '{}'::jsonb,
    now(),
    now()
  ),
  (
    '00000000-0000-0000-0000-000000000000',
    '10000000-0000-4000-8000-000000000003',
    'authenticated',
    'authenticated',
    'deletion-contract@example.invalid',
    '',
    now(),
    '{}'::jsonb,
    '{}'::jsonb,
    now(),
    now()
  );

insert into public.profiles (user_id, username, display_name)
values
  (
    '10000000-0000-4000-8000-000000000001',
    'owner-contract',
    'Owner Contract'
  ),
  (
    '10000000-0000-4000-8000-000000000002',
    'taken-contract',
    'Other Contract'
  );

set local request.jwt.claim.sub =
  '10000000-0000-4000-8000-000000000001';

select is(
  public.is_username_available('taken-contract'),
  false,
  'another owner username is unavailable'
);
select is(
  public.is_username_available('TAKEN-CONTRACT'),
  false,
  'availability is case-insensitive'
);
select is(
  public.is_username_available('owner-contract'),
  true,
  'the caller current username remains available to that caller'
);
select is(
  public.is_username_available('free-contract'),
  true,
  'an unclaimed valid username is available'
);
select is(
  public.is_username_available('admin'),
  false,
  'a reserved username is unavailable'
);
select is(
  public.is_username_available('demo'),
  false,
  'the bundled demo route cannot be claimed'
);
select is(
  public.is_username_available('-invalid-'),
  false,
  'a malformed username is unavailable'
);

insert into public.published_cvs (
  id,
  user_id,
  username,
  storage_path,
  original_filename,
  file_size,
  page_count,
  scan_status
)
values
  (
    '20000000-0000-4000-8000-000000000001',
    '10000000-0000-4000-8000-000000000001',
    'owner-contract',
    '10000000-0000-4000-8000-000000000001/current.pdf',
    'synthetic-contract.pdf',
    1024,
    1,
    'likely_resume'
  ),
  (
    '20000000-0000-4000-8000-000000000002',
    '10000000-0000-4000-8000-000000000002',
    'taken-contract',
    '10000000-0000-4000-8000-000000000002/current.pdf',
    'other-synthetic-contract.pdf',
    2048,
    2,
    'uncertain'
  );

insert into public.tracking_links (
  owner_id,
  published_cv_id,
  private_label,
  code
)
values
  (
    '10000000-0000-4000-8000-000000000001',
    '20000000-0000-4000-8000-000000000001',
    'Synthetic contract link',
    '0123456789abcdef01234567'
  ),
  (
    '10000000-0000-4000-8000-000000000002',
    '20000000-0000-4000-8000-000000000002',
    'Other synthetic contract link',
    '89abcdef0123456701234567'
  );

select ok(
  (
    public.get_cv_view_insights(
      '20000000-0000-4000-8000-000000000001',
      7
    ) -> 'trackingLinks' -> 0
  ) ? 'createdAt',
  'trackingLinks includes createdAt'
);

select ok(
  not has_function_privilege(
    'anon',
    'public.is_username_available(text)',
    'EXECUTE'
  ),
  'anon cannot execute username availability'
);
select ok(
  has_function_privilege(
    'authenticated',
    'public.is_username_available(text)',
    'EXECUTE'
  ),
  'authenticated callers can execute username availability'
);
select ok(
  not has_function_privilege(
    'authenticated',
    'public.upsert_cv_metadata(text,text,bigint,integer,text)',
    'EXECUTE'
  ),
  'authenticated clients cannot self-assert PDF metadata'
);
select ok(
  not has_function_privilege(
    'authenticated',
    'public.commit_cv_upload_internal(uuid,text,text,bigint,integer,text)',
    'EXECUTE'
  ),
  'authenticated clients cannot call the upload finalizer'
);
select ok(
  has_function_privilege(
    'service_role',
    'public.commit_cv_upload_internal(uuid,text,text,bigint,integer,text)',
    'EXECUTE'
  ),
  'only the server role can commit a validated upload'
);
select ok(
  not has_table_privilege(
    'authenticated',
    'public.published_cvs',
    'INSERT'
  ),
  'authenticated clients cannot insert publication rows directly'
);
select ok(
  not has_table_privilege(
    'authenticated',
    'public.published_cvs',
    'UPDATE'
  ),
  'authenticated clients cannot bypass controlled publication updates'
);
select ok(
  not has_table_privilege(
    'authenticated',
    'public.published_cvs',
    'DELETE'
  ),
  'authenticated clients cannot strand Storage by deleting metadata'
);
select ok(
  not has_table_privilege(
    'authenticated',
    'public.profiles',
    'UPDATE'
  ),
  'authenticated clients cannot reactivate a deletion-pending profile'
);

set local role authenticated;
set local request.jwt.claim.sub =
  '10000000-0000-4000-8000-000000000001';

select is(
  (select count(*) from public.profiles),
  1::bigint,
  'RLS exposes only the caller profile'
);
select is(
  (select count(*) from public.published_cvs),
  1::bigint,
  'RLS exposes only the caller publication row'
);
select is(
  (select count(*) from public.tracking_links),
  1::bigint,
  'RLS exposes only the caller tracking links'
);
select throws_ok(
  $$select count(*) from public.cv_view_events$$,
  'authenticated owners cannot query raw visitor hashes'
);
select throws_ok(
  $$
    select public.get_cv_view_insights(
      '20000000-0000-4000-8000-000000000002',
      7
    )
  $$,
  'an owner cannot request another owner analytics'
);

set local request.jwt.claim.sub =
  '10000000-0000-4000-8000-000000000002';
select is(
  (
    select count(*)
    from public.profiles
    where user_id = '10000000-0000-4000-8000-000000000001'
  ),
  0::bigint,
  'another authenticated user cannot select the owner profile'
);

reset role;
set local role anon;
select throws_ok(
  $$select count(*) from public.published_cvs$$,
  'anonymous visitors cannot query publication rows directly'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub =
  '10000000-0000-4000-8000-000000000003';
select lives_ok(
  $$select public.request_account_deletion()$$,
  'an account without a claimed username can persist a deletion request'
);

reset role;
select ok(
  exists (
    select 1
    from private.account_deletion_requests request
    where request.user_id = '10000000-0000-4000-8000-000000000003'
  ),
  'the account deletion request is durable without a profile row'
);

set local role authenticated;
set local request.jwt.claim.sub =
  '10000000-0000-4000-8000-000000000003';
select throws_ok(
  $$
    select public.claim_username(
      'deletion-pending',
      'Deletion Pending',
      null
    )
  $$,
  'a deletion-pending account cannot reactivate by claiming a username'
);

reset role;

select * from finish();
rollback;
