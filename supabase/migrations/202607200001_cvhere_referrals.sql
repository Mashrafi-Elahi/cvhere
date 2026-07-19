-- Free referral recognition for CVHere 1.1.
--
-- A referral is verified only after the invited account claims an active
-- CVHere username. No cash, subscription, or entitlement is granted.

create table private.referrals (
  referrer_user_id uuid not null
    references auth.users(id) on delete cascade,
  referred_user_id uuid primary key
    references auth.users(id) on delete cascade,
  referrer_username extensions.citext not null,
  created_at timestamptz not null default now(),
  constraint referrals_not_self
    check (referrer_user_id <> referred_user_id)
);

create index referrals_referrer_idx
  on private.referrals (referrer_user_id, created_at desc);

revoke all on private.referrals from public, anon, authenticated;

create or replace function public.register_referral(
  p_referrer_username text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := auth.uid();
  normalized_username text := lower(btrim(p_referrer_username));
  referrer_id uuid;
begin
  if caller_id is null then
    raise exception 'authentication_required' using errcode = '42501';
  end if;

  if not private.is_valid_username(normalized_username) then
    raise exception 'invalid_referrer' using errcode = '22023';
  end if;

  -- Referral attribution is a signup-only action. An existing profile means
  -- the caller has already claimed a CVHere identity, so a later crafted
  -- /profile?ref=... visit must not be able to credit a different account.
  if exists (
    select 1
    from public.profiles caller_profile
    where caller_profile.user_id = caller_id
  ) then
    return;
  end if;

  select profile.user_id
  into referrer_id
  from public.profiles profile
  where profile.username = normalized_username
    and profile.is_active
    and profile.user_id <> caller_id
  limit 1;

  if referrer_id is null then
    return;
  end if;

  insert into private.referrals (
    referrer_user_id,
    referred_user_id,
    referrer_username
  )
  values (
    referrer_id,
    caller_id,
    normalized_username
  )
  on conflict (referred_user_id) do nothing;
end;
$$;

create or replace function public.get_referral_count()
returns bigint
language sql
stable
security definer
set search_path = ''
as $$
  select count(*)
  from private.referrals referral
  join public.profiles referred_profile
    on referred_profile.user_id = referral.referred_user_id
  where referral.referrer_user_id = auth.uid()
    and referred_profile.is_active;
$$;

revoke all on function public.register_referral(text) from public, anon;
revoke all on function public.get_referral_count() from public, anon;
grant execute on function public.register_referral(text) to authenticated;
grant execute on function public.get_referral_count() to authenticated;
