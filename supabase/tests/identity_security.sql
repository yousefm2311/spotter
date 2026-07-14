begin;

create extension if not exists pgtap with schema extensions;

select plan(42);

create or replace function public.identity_test_set_auth(test_user_id uuid)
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

create or replace function public.identity_test_set_anon()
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
        '40000000-0000-0000-0000-000000000001',
        'authenticated',
        'authenticated',
        'identity-a@example.com',
        'not-used',
        now(),
        '{"full_name":"Identity A"}'::jsonb,
        now(),
        now()
      ),
      (
        '00000000-0000-0000-0000-000000000000',
        '50000000-0000-0000-0000-000000000002',
        'authenticated',
        'authenticated',
        'identity-b@example.com',
        'not-used',
        now(),
        '{"full_name":"Identity B"}'::jsonb,
        now(),
        now()
      )
  $$,
  'identity test users are created through auth trigger'
);

select public.identity_test_set_auth('40000000-0000-0000-0000-000000000001');

select isnt(
  (select id from public.identity_start_verification('start-a')),
  null,
  'user A starts verification only through RPC'
);

select results_eq(
  $$ select status, current_step, provider_availability from public.identity_verifications $$,
  $$ values ('provider_unavailable'::text, 'provider_unavailable'::text, 'unavailable'::text) $$,
  'no production provider creates provider-unavailable state'
);

select is(
  (select count(*) from public.identity_verifications),
  1::bigint,
  'user A sees only own verification'
);

select is(
  (
    select id
    from public.identity_start_verification('start-a')
  ),
  (
    select id
    from public.identity_verifications
    where user_id = '40000000-0000-0000-0000-000000000001'
  ),
  'duplicate start with same idempotency key returns same active attempt'
);

select throws_ok(
  $$
    insert into public.identity_verifications(user_id, attempt_number, status, current_step)
    values ('40000000-0000-0000-0000-000000000001', 99, 'verified', 'status')
  $$,
  '42501',
  null,
  'client cannot directly create verification rows'
);

select throws_ok(
  $$
    update public.identity_verifications
    set status = 'verified'
  $$,
  '42501',
  null,
  'client cannot set verified status'
);

select throws_ok(
  $$
    update public.execution_eligibility
    set status = 'verified'
  $$,
  '42501',
  null,
  'client cannot update execution eligibility'
);

select public.identity_test_set_auth('50000000-0000-0000-0000-000000000002');

select is_empty(
  $$ select id from public.identity_verifications $$,
  'user B cannot read user A verification'
);

reset role;

insert into public.identity_documents(
  verification_id,
  user_id,
  side,
  storage_path,
  mime_type,
  byte_size,
  sha256_hash,
  confirmed_at
)
select
  id,
  user_id,
  'front',
  user_id::text || '/' || id::text || '/front.jpg',
  'image/jpeg',
  1024,
  repeat('a', 64),
  now()
from public.identity_verifications
where user_id = '40000000-0000-0000-0000-000000000001';

select public.identity_test_set_auth('50000000-0000-0000-0000-000000000002');

select is_empty(
  $$ select id from public.identity_documents $$,
  'user B cannot read user A identity documents'
);

select throws_ok(
  $$
    insert into public.risk_events(user_id, event_type)
    values ('50000000-0000-0000-0000-000000000002', 'client_try')
  $$,
  '42501',
  null,
  'users cannot write risk events'
);

select public.identity_test_set_anon();

select throws_ok(
  $$ select public.identity_start_verification('anon-start') $$,
  '42501',
  null,
  'anonymous cannot execute start RPC'
);

select throws_ok(
  $$ select id from public.identity_verifications $$,
  '42501',
  null,
  'anonymous cannot read identity verifications'
);

reset role;

select throws_ok(
  $$
    insert into public.identity_documents(
      verification_id,
      user_id,
      side,
      storage_path,
      mime_type,
      byte_size,
      sha256_hash
    )
    select
      id,
      user_id,
      'back',
      user_id::text || '/' || id::text || '/back.jpg',
      'image/jpeg',
      1024,
      repeat('a', 64)
    from public.identity_verifications
    where user_id = '40000000-0000-0000-0000-000000000001'
  $$,
  '23505',
  null,
  'front and back cannot share the same image hash'
);

select throws_ok(
  $$
    select id
    from public.identity_apply_trusted_decision(
      (
        select id
        from public.identity_verifications
        where user_id = '40000000-0000-0000-0000-000000000001'
      ),
      'verified',
      null
    )
  $$,
  'P0001',
  null,
  'trusted server decision cannot verify a pre-submission attempt'
);

reset role;
update public.identity_verifications
set status = 'submitted', current_step = 'status'
where user_id = '40000000-0000-0000-0000-000000000001';

select isnt(
  (
    select id
    from public.identity_apply_trusted_decision(
      (
        select id
        from public.identity_verifications
        where user_id = '40000000-0000-0000-0000-000000000001'
      ),
      'verified',
      null
    )
  ),
  null,
  'trusted server decision can verify only after submission'
);

select results_eq(
  $$
    select status from public.execution_eligibility
    where user_id = '40000000-0000-0000-0000-000000000001'
  $$,
  $$ values ('verified'::text) $$,
  'verified transition updates execution eligibility'
);

select results_eq(
  $$
    select execution_eligibility_status from public.profiles
    where id = '40000000-0000-0000-0000-000000000001'
  $$,
  $$ values ('verified'::text) $$,
  'verified transition updates profile read-only eligibility state'
);

insert into public.identity_verifications(
  user_id,
  attempt_number,
  status,
  current_step,
  provider_availability
)
values (
  '50000000-0000-0000-0000-000000000002',
  1,
  'pending_manual_review',
  'status',
  'test_only'
);

select isnt(
  (
    select id
    from public.identity_apply_trusted_decision(
      (
        select id
        from public.identity_verifications
        where user_id = '50000000-0000-0000-0000-000000000002'
      ),
      'rejected',
      'document_unreadable'
    )
  ),
  null,
  'trusted rejected decision is accepted'
);

select results_eq(
  $$
    select status from public.execution_eligibility
    where user_id = '50000000-0000-0000-0000-000000000002'
  $$,
  $$ values ('rejected'::text) $$,
  'rejected transition does not set eligibility verified'
);

select results_eq(
  $$ select public, file_size_limit from storage.buckets where id = 'identity-documents' $$,
  $$ values (false, 6291456::bigint) $$,
  'identity document bucket is private with size limit'
);

select results_eq(
  $$ select allowed_mime_types from storage.buckets where id = 'identity-documents' $$,
  $$ values (array['image/jpeg', 'image/png', 'image/webp']::text[]) $$,
  'identity document bucket limits MIME types'
);

select function_privs_are(
  'public',
  'identity_apply_trusted_decision',
  array['uuid', 'text', 'text'],
  'authenticated',
  array[]::text[],
  'authenticated cannot execute trusted decision function'
);

select function_privs_are(
  'public',
  'identity_apply_trusted_decision',
  array['uuid', 'text', 'text'],
  'anon',
  array[]::text[],
  'anonymous cannot execute trusted decision function'
);

select function_privs_are(
  'public',
  'identity_apply_trusted_decision',
  array['uuid', 'text', 'text'],
  'service_role',
  array['EXECUTE'],
  'service role can execute trusted decision function'
);

select function_privs_are(
  'public',
  'identity_claim_idempotency',
  array['text', 'text', 'text', 'uuid'],
  'authenticated',
  array[]::text[],
  'authenticated cannot directly claim idempotency keys'
);

select function_privs_are(
  'public',
  'identity_complete_idempotency',
  array['text', 'text', 'text', 'uuid', 'jsonb', 'text'],
  'authenticated',
  array[]::text[],
  'authenticated cannot directly complete idempotency keys'
);

select function_privs_are(
  'public',
  'identity_complete_document_delete',
  array['uuid', 'text', 'text'],
  'authenticated',
  array[]::text[],
  'authenticated cannot execute legacy cleanup completion helper'
);

select function_privs_are(
  'public',
  'identity_mark_document_cleanup_failed',
  array['text', 'text'],
  'authenticated',
  array[]::text[],
  'authenticated cannot execute legacy cleanup failure helper'
);

select function_privs_are(
  'public',
  'identity_mark_document_cleanup_done',
  array['text'],
  'authenticated',
  array[]::text[],
  'authenticated cannot execute path-only cleanup done helper'
);

select function_privs_are(
  'public',
  'identity_mark_document_cleanup_done',
  array['uuid', 'uuid', 'text', 'text', 'text'],
  'service_role',
  array['EXECUTE'],
  'service role can execute ownership-scoped cleanup done helper'
);

select function_privs_are(
  'public',
  'identity_mark_document_cleanup_failed',
  array['uuid', 'uuid', 'text', 'text', 'text'],
  'service_role',
  array['EXECUTE'],
  'service role can execute ownership-scoped cleanup failure helper'
);

select function_privs_are(
  'public',
  'identity_complete_document_delete',
  array['uuid', 'uuid', 'text', 'text', 'uuid'],
  'service_role',
  array['EXECUTE'],
  'service role can execute ownership-scoped cleanup completion helper'
);

select function_privs_are(
  'public',
  'identity_confirm_document',
  array['uuid', 'text', 'text', 'integer', 'text', 'text'],
  'authenticated',
  array[]::text[],
  'authenticated cannot execute legacy document confirmation function'
);

select function_privs_are(
  'public',
  'identity_server_confirm_document',
  array['uuid', 'uuid', 'text', 'text', 'text', 'integer', 'text', 'text', 'text', 'text'],
  'authenticated',
  array[]::text[],
  'authenticated cannot execute server-only document confirmation function'
);

select function_privs_are(
  'public',
  'identity_server_confirm_document',
  array['uuid', 'uuid', 'text', 'text', 'text', 'integer', 'text', 'text', 'text', 'text'],
  'service_role',
  array['EXECUTE'],
  'service role can execute server-only document confirmation function'
);

select public.identity_test_set_auth('40000000-0000-0000-0000-000000000001');

select is_empty(
  $$
    select policyname
    from pg_policies
    where schemaname = 'storage'
      and tablename = 'objects'
      and policyname in (
        'identity_documents_owner_insert',
        'identity_documents_owner_delete_draft'
      )
  $$,
  'direct client identity storage insert and delete policies are removed'
);

select throws_ok(
  $$
    select public.identity_record_consent(
      (
        select id
        from public.identity_verifications
        where user_id = '40000000-0000-0000-0000-000000000001'
      ),
      'identity-consent-v1',
      'identity-retention-policy-pending-v1',
      true,
      true,
      true,
      true,
      true,
      true,
      true,
      'consent-pending',
      repeat('a', 64)
    )
  $$,
  'P0001',
  null,
  'pending retention policy cannot be accepted while provider is unavailable'
);

select is(
  (
    select expires_at
    from public.identity_verifications
    where user_id = '40000000-0000-0000-0000-000000000001'
  ),
  null,
  'verification expiry is not invented without configured provider policy'
);

select throws_ok(
  $$
    select public.identity_cancel_draft(
      (
        select id
        from public.identity_verifications
        where user_id = '40000000-0000-0000-0000-000000000001'
      ),
      'cancel-submitted',
      repeat('b', 64)
    )
  $$,
  'P0001',
  null,
  'submitted verification cannot be cancelled by client'
);

select has_table(
  'public',
  'identity_provider_config',
  'provider availability is server configuration backed by a table'
);

select has_table(
  'public',
  'identity_rate_limits',
  'rate limiting is backed by a database table'
);

select * from finish();

rollback;
