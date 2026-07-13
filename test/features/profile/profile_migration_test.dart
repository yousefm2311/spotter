import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  late String sql;

  setUpAll(() {
    sql = File(
      'supabase/migrations/20260713125224_unified_profile_foundation.sql',
    ).readAsStringSync();
  });

  test('migration creates only phase 3 profile tables and bucket', () {
    expect(
      sql,
      contains('create table if not exists public.user_private_data'),
    );
    expect(sql, contains('create table if not exists public.user_settings'));
    expect(sql, contains('create table if not exists public.user_devices'));
    expect(sql, contains('create table if not exists public.saved_places'));
    expect(sql, contains("'profile-avatars'"));
    expect(sql, isNot(contains('identity_verifications')));
    expect(sql, isNot(contains('identity_documents')));
    expect(sql, isNot(contains('account_type')));
    expect(sql, isNot(contains('user_type')));
  });

  test('migration enables owner scoped RLS and safe functions', () {
    expect(
      sql,
      contains(
        'alter table public.user_private_data enable row level security',
      ),
    );
    expect(
      sql,
      contains('alter table public.user_settings enable row level security'),
    );
    expect(
      sql,
      contains('alter table public.user_devices enable row level security'),
    );
    expect(
      sql,
      contains('alter table public.saved_places enable row level security'),
    );
    expect(sql, contains('auth.uid() = user_id'));
    expect(sql, contains('set_default_saved_place'));
    expect(sql, contains('create_saved_place'));
    expect(sql, contains('update_saved_place'));
    expect(sql, contains('rename_current_device'));
    expect(sql, contains('request_account_deletion'));
    expect(sql, contains('cancel_account_deletion_request'));
    expect(sql, contains('revoke_other_devices'));
    expect(
      sql,
      contains('revoke all on function public.register_current_device'),
    );
    expect(
      sql,
      contains('grant select on public.user_devices to authenticated'),
    );
    expect(sql.toLowerCase(), isNot(contains('revoked_at = null')));
    expect(sql, contains('pg_advisory_xact_lock'));
  });
}
