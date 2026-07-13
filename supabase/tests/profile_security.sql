begin;

create extension if not exists pgtap with schema extensions;

select plan(46);

create or replace function public.test_set_auth(test_user_id uuid)
returns void
language plpgsql
set search_path = public, pg_temp
as $$
begin
  reset role;
  perform set_config('request.jwt.claim.sub', test_user_id::text, true);
  perform set_config('request.jwt.claim.role', 'authenticated', true);
  set local role authenticated;
end;
$$;

create or replace function public.test_set_anon()
returns void
language plpgsql
set search_path = public, pg_temp
as $$
begin
  reset role;
  perform set_config('request.jwt.claim.sub', '', true);
  perform set_config('request.jwt.claim.role', 'anon', true);
  set local role anon;
end;
$$;

select lives_ok(
  $$
    insert into auth.users (
      instance_id,
      id,
      aud,
      role,
      email,
      encrypted_password,
      email_confirmed_at,
      raw_user_meta_data,
      created_at,
      updated_at
    )
    values
      (
        '00000000-0000-0000-0000-000000000000',
        '10000000-0000-0000-0000-000000000001',
        'authenticated',
        'authenticated',
        'user-a@example.com',
        'not-used',
        now(),
        '{"full_name":"User A"}'::jsonb,
        now(),
        now()
      ),
      (
        '00000000-0000-0000-0000-000000000000',
        '20000000-0000-0000-0000-000000000002',
        'authenticated',
        'authenticated',
        'user-b@example.com',
        'not-used',
        now(),
        '{"full_name":"User B"}'::jsonb,
        now(),
        now()
      )
  $$,
  'auth user insert runs handle_new_user and dependent profile trigger'
);

select is(
  (select count(*) from public.profiles where id in (
    '10000000-0000-0000-0000-000000000001',
    '20000000-0000-0000-0000-000000000002'
  )),
  2::bigint,
  'handle_new_user creates profile rows'
);

select is(
  (select count(*) from public.user_private_data where user_id in (
    '10000000-0000-0000-0000-000000000001',
    '20000000-0000-0000-0000-000000000002'
  )),
  2::bigint,
  'ensure_profile_private_rows creates private rows without auth.uid'
);

select is(
  (select count(*) from public.user_settings where user_id in (
    '10000000-0000-0000-0000-000000000001',
    '20000000-0000-0000-0000-000000000002'
  )),
  2::bigint,
  'ensure_profile_private_rows creates settings rows without auth.uid'
);

select lives_ok(
  $$
    insert into auth.users (
      instance_id,
      id,
      aud,
      role,
      email,
      encrypted_password,
      email_confirmed_at,
      raw_user_meta_data,
      created_at,
      updated_at
    )
    values (
      '00000000-0000-0000-0000-000000000000',
      '30000000-0000-0000-0000-000000000003',
      'authenticated',
      'authenticated',
      'server-created@example.com',
      'not-used',
      now(),
      '{"full_name":"Server Seed"}'::jsonb,
      now(),
      now()
    );
    delete from public.user_settings
    where user_id = '30000000-0000-0000-0000-000000000003';
    delete from public.user_private_data
    where user_id = '30000000-0000-0000-0000-000000000003';
    delete from public.profiles
    where id = '30000000-0000-0000-0000-000000000003';
    insert into public.profiles(id, full_name, theme_mode, account_status, execution_eligibility_status)
    values (
      '30000000-0000-0000-0000-000000000003',
      'Server Created',
      'system',
      'active',
      'not_started'
    )
  $$,
  'trusted server-side profile creation also creates dependent rows'
);

select is(
  (select count(*) from public.user_private_data where user_id = '30000000-0000-0000-0000-000000000003'),
  1::bigint,
  'profile backfill/trigger behavior creates private row for server profile'
);

select function_privs_are(
  'public',
  'ensure_profile_private_rows',
  array[]::text[],
  'authenticated',
  array[]::text[],
  'authenticated cannot directly execute trigger-only profile function'
);

select function_privs_are(
  'public',
  'limit_saved_places',
  array[]::text[],
  'authenticated',
  array[]::text[],
  'authenticated cannot directly execute trigger-only saved-place function'
);

select public.test_set_anon();

select throws_ok(
  $$ select id from public.profiles $$,
  '42501',
  null,
  'anonymous cannot read profiles'
);

select public.test_set_auth('10000000-0000-0000-0000-000000000001');

select results_eq(
  $$ select id from public.profiles order by id $$,
  $$ values ('10000000-0000-0000-0000-000000000001'::uuid) $$,
  'user A reads only own profile'
);

select lives_ok(
  $$
    update public.profiles
    set
      full_name = 'User A Updated',
      bio = 'Safe bio',
      preferred_locale = 'ar',
      theme_mode = 'dark',
      avatar_path = '10000000-0000-0000-0000-000000000001/avatar.jpg'
    where id = '10000000-0000-0000-0000-000000000001'
  $$,
  'user A can update safe profile fields'
);

select throws_ok(
  $$
    update public.profiles
    set account_status = 'disabled'
    where id = '10000000-0000-0000-0000-000000000001'
  $$,
  '42501',
  null,
  'user A cannot update account_status'
);

select throws_ok(
  $$
    update public.profiles
    set execution_eligibility_status = 'verified'
    where id = '10000000-0000-0000-0000-000000000001'
  $$,
  '42501',
  null,
  'user A cannot update execution eligibility status'
);

select results_eq(
  $$ select user_id from public.user_private_data order by user_id $$,
  $$ values ('10000000-0000-0000-0000-000000000001'::uuid) $$,
  'user A reads only own private data'
);

select results_eq(
  $$ select user_id from public.user_settings order by user_id $$,
  $$ values ('10000000-0000-0000-0000-000000000001'::uuid) $$,
  'user A reads only own settings'
);

select throws_ok(
  $$
    update public.user_private_data
    set deletion_request_status = 'processing'
    where user_id = '10000000-0000-0000-0000-000000000001'
  $$,
  '42501',
  null,
  'user A cannot set private deletion processing state'
);

select lives_ok(
  $$ update public.user_settings set marketing_enabled = true where user_id = '10000000-0000-0000-0000-000000000001' $$,
  'user A can update own safe settings'
);

select public.test_set_anon();

select throws_ok(
  $$ select user_id from public.user_private_data $$,
  '42501',
  null,
  'anonymous cannot read private data'
);

select public.test_set_auth('10000000-0000-0000-0000-000000000001');

select throws_ok(
  $$
    insert into public.user_devices(user_id, installation_id_hash, device_label)
    values ('10000000-0000-0000-0000-000000000001', repeat('a', 64), 'Direct')
  $$,
  '42501',
  null,
  'user A cannot directly insert user_devices'
);

select lives_ok(
  $$
    select public.register_current_device(repeat('a', 64), 'A Device', 'android', 'test-os', '1.0.0+1')
  $$,
  'user A registers current device through RPC'
);

select is(
  (select count(*) from public.user_devices where user_id = '10000000-0000-0000-0000-000000000001'),
  1::bigint,
  'user A has one device'
);

select public.test_set_auth('20000000-0000-0000-0000-000000000002');

select lives_ok(
  $$
    select public.register_current_device(repeat('b', 64), 'B Device', 'ios', 'test-os', '1.0.0+1')
  $$,
  'user B registers own device'
);

select is(
  (select count(*) from public.user_devices),
  1::bigint,
  'user B reads only own device'
);

select lives_ok(
  $$
    select public.revoke_user_device(
      (select id from public.user_devices where installation_id_hash = repeat('a', 64))
    )
  $$,
  'user B cannot revoke user A device and RPC remains controlled'
);

select public.test_set_auth('10000000-0000-0000-0000-000000000001');

select is(
  (select revoked_at is null from public.user_devices where installation_id_hash = repeat('a', 64)),
  true,
  'cross-user revoke did not affect user A device'
);

select lives_ok(
  $$
    select public.revoke_user_device(
      (select id from public.user_devices where installation_id_hash = repeat('a', 64))
    )
  $$,
  'user A revokes own device'
);

select isnt(
  (select revoked_at from public.user_devices where installation_id_hash = repeat('a', 64)),
  null,
  'own device is revoked'
);

select isnt(
  (select revoked_at from public.register_current_device(repeat('a', 64), 'A Device', 'android', 'later', '1.0.0+2')),
  null,
  'registering revoked installation returns revoked row'
);

select isnt(
  (select revoked_at from public.user_devices where installation_id_hash = repeat('a', 64)),
  null,
  'normal registration does not reactivate revoked row'
);

select throws_ok(
  $$
    update public.user_devices
    set revoked_at = null
    where installation_id_hash = repeat('a', 64)
  $$,
  '42501',
  null,
  'user A cannot directly clear revoked_at'
);

select public.test_set_anon();

select throws_ok(
  $$ select public.register_current_device(repeat('z', 64), 'Anon', 'web', '', '') $$,
  '42501',
  null,
  'anonymous cannot execute device RPC'
);

select function_privs_are(
  'public',
  'register_current_device',
  array['text', 'text', 'text', 'text', 'text'],
  'anon',
  array[]::text[],
  'anon has no device RPC execute privilege'
);

select public.test_set_auth('10000000-0000-0000-0000-000000000001');

select lives_ok(
  $$
    select public.create_saved_place('Home', 'Street 1', 'Cairo', 'Cairo', 'EG', null, true)
  $$,
  'user A creates saved place through RPC'
);

select lives_ok(
  $$
    select public.create_saved_place('Work', 'Street 2', 'Cairo', 'Cairo', 'EG', null, true)
  $$,
  'user A creates second default place through RPC'
);

select is(
  (select count(*) from public.saved_places where is_default),
  1::bigint,
  'only one default saved place exists for user A'
);

select throws_ok(
  $$
    select public.create_saved_place('Work', 'Street 2', 'Cairo', 'Cairo', 'EG', null, false)
  $$,
  '23505',
  null,
  'duplicate saved place is rejected'
);

select lives_ok(
  $$
    select public.create_saved_place('P' || n::text, 'Address ' || n::text, 'Cairo', 'Cairo', 'EG', null, false)
    from generate_series(3, 20) as n
  $$,
  'user A reaches exactly 20 saved places through controlled RPC'
);

select throws_ok(
  $$
    select public.create_saved_place('Overflow', 'Address 21', 'Cairo', 'Cairo', 'EG', null, false)
  $$,
  'P0001',
  null,
  'saved place limit cannot exceed 20'
);

select throws_ok(
  $$
    insert into public.saved_places(user_id, label, address_line, city, governorate)
    values ('10000000-0000-0000-0000-000000000001', 'Direct', 'Direct', 'Cairo', 'Cairo')
  $$,
  '42501',
  null,
  'direct saved place insert is denied'
);

select public.test_set_auth('20000000-0000-0000-0000-000000000002');

select is_empty(
  $$ select id from public.saved_places where label = 'Home' $$,
  'user B cannot read user A saved place'
);

select public.test_set_auth('10000000-0000-0000-0000-000000000001');

select lives_ok(
  $$
    insert into storage.objects(bucket_id, name, owner, metadata)
    values (
      'profile-avatars',
      '10000000-0000-0000-0000-000000000001/avatar.jpg',
      '10000000-0000-0000-0000-000000000001',
      '{"mimetype":"image/jpeg","size":1024}'::jsonb
    )
  $$,
  'user A can insert own avatar object path'
);

select public.test_set_auth('20000000-0000-0000-0000-000000000002');

select is_empty(
  $$ select name from storage.objects where name = '10000000-0000-0000-0000-000000000001/avatar.jpg' $$,
  'user B cannot read user A avatar object path'
);

select throws_ok(
  $$
    delete from storage.objects
    where name = '10000000-0000-0000-0000-000000000001/avatar.jpg'
  $$,
  '42501',
  null,
  'user B cannot delete user A avatar object path'
);

reset role;

select results_eq(
  $$ select public from storage.buckets where id = 'profile-avatars' $$,
  $$ values (false) $$,
  'profile avatars bucket is private'
);

select results_eq(
  $$ select file_size_limit from storage.buckets where id = 'profile-avatars' $$,
  $$ values (2097152::bigint) $$,
  'profile avatars bucket enforces 2MB limit'
);

select results_eq(
  $$ select allowed_mime_types from storage.buckets where id = 'profile-avatars' $$,
  $$ values (array['image/jpeg', 'image/png', 'image/webp']::text[]) $$,
  'profile avatars bucket limits MIME types'
);

select * from finish();

rollback;
