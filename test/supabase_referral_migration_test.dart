import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('referral migration keeps credit private, unique and owner scoped', () {
    final String sql = File(
      'supabase/migrations/202607200001_cvhere_referrals.sql',
    ).readAsStringSync();

    expect(sql, contains('create table private.referrals'));
    expect(sql, contains('referred_user_id uuid primary key'));
    expect(sql, contains('check (referrer_user_id <> referred_user_id)'));
    expect(sql, contains('on conflict (referred_user_id) do nothing'));
    expect(
      sql,
      contains(
        'from public.profiles caller_profile\n'
        '    where caller_profile.user_id = caller_id',
      ),
    );
    expect(sql, contains('where referral.referrer_user_id = auth.uid()'));
    expect(sql, contains('and referred_profile.is_active'));
    expect(
      sql,
      contains(
        'revoke all on private.referrals from public, anon, authenticated',
      ),
    );
    expect(
      sql,
      contains(
        'grant execute on function public.get_referral_count() '
        'to authenticated',
      ),
    );
  });
}
