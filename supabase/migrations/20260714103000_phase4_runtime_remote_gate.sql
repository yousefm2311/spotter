set check_function_bodies = off;

alter table public.identity_idempotency_keys
  add column if not exists result_type text,
  add column if not exists response_snapshot jsonb,
  add column if not exists started_at timestamptz not null default now(),
  add column if not exists completed_at timestamptz;

alter table public.identity_idempotency_keys
  drop constraint if exists identity_idempotency_keys_status_check;

alter table public.identity_idempotency_keys
  add constraint identity_idempotency_keys_status_check
  check (status in ('started', 'completed', 'failed_retryable', 'failed_final'));

create table if not exists public.identity_rate_limits (
  user_id uuid not null references auth.users(id) on delete cascade,
  operation text not null,
  window_started_at timestamptz not null,
  attempt_count integer not null default 0,
  primary key (user_id, operation, window_started_at)
);

alter table public.identity_rate_limits enable row level security;
revoke all on public.identity_rate_limits from anon, authenticated;

alter table public.identity_documents
  add column if not exists lifecycle_status text not null default 'draft',
  add column if not exists cleanup_status text not null default 'none',
  add column if not exists cleanup_requested_at timestamptz,
  add column if not exists cleanup_completed_at timestamptz;

alter table public.identity_documents
  drop constraint if exists identity_documents_lifecycle_status_check;

alter table public.identity_documents
  add constraint identity_documents_lifecycle_status_check
  check (lifecycle_status in ('draft', 'submitted', 'locked', 'pending_deletion', 'deleted', 'cleanup_failed'));

alter table public.identity_documents
  drop constraint if exists identity_documents_cleanup_status_check;

alter table public.identity_documents
  add constraint identity_documents_cleanup_status_check
  check (cleanup_status in ('none', 'requested', 'storage_delete_pending', 'storage_deleted', 'metadata_deleted', 'cleanup_failed'));

create table if not exists public.identity_consents (
  id uuid primary key default gen_random_uuid(),
  verification_id uuid not null references public.identity_verifications(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  consent_version text not null,
  policy_version text not null,
  document_processing boolean not null,
  ocr_processing boolean not null,
  biometric_processing boolean not null,
  liveness_processing boolean not null,
  face_comparison boolean not null,
  manual_review boolean not null,
  retention_policy boolean not null,
  payload_hash text not null,
  accepted_at timestamptz not null default now()
);

alter table public.identity_consents enable row level security;
revoke all on public.identity_consents from anon, authenticated;

create or replace function public.identity_claim_idempotency(
  p_operation text,
  p_idempotency_key text,
  p_payload_hash text,
  p_verification_id uuid default null
)
returns public.identity_idempotency_keys
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  current_user_id uuid := auth.uid();
  row_value public.identity_idempotency_keys;
begin
  if current_user_id is null then
    raise exception 'authenticated user required' using errcode = '28000';
  end if;
  if nullif(trim(p_operation), '') is null
    or nullif(trim(p_idempotency_key), '') is null
    or nullif(trim(p_payload_hash), '') is null then
    raise exception 'idempotency inputs required' using errcode = '22023';
  end if;

  insert into public.identity_idempotency_keys(
    user_id,
    operation,
    idempotency_key,
    payload_hash,
    verification_id,
    status,
    started_at,
    expires_at
  )
  values (
    current_user_id,
    p_operation,
    p_idempotency_key,
    p_payload_hash,
    p_verification_id,
    'started',
    now(),
    now() + interval '24 hours'
  )
  on conflict on constraint identity_idempotency_keys_pkey do nothing;

  select *
  into row_value
  from public.identity_idempotency_keys
  where user_id = current_user_id
    and identity_idempotency_keys.operation = p_operation
    and identity_idempotency_keys.idempotency_key = p_idempotency_key
  for update;

  if row_value.payload_hash is distinct from p_payload_hash then
    raise exception 'idempotency payload mismatch' using errcode = '22023';
  end if;

  return row_value;
end;
$$;

create or replace function public.identity_complete_idempotency(
  operation text,
  idempotency_key text,
  result_type text,
  result_reference uuid default null,
  response_snapshot jsonb default null,
  status text default 'completed'
)
returns public.identity_idempotency_keys
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  current_user_id uuid := auth.uid();
  row_value public.identity_idempotency_keys;
begin
  if current_user_id is null then
    raise exception 'authenticated user required' using errcode = '28000';
  end if;
  update public.identity_idempotency_keys
  set
    status = identity_complete_idempotency.status,
    result_type = identity_complete_idempotency.result_type,
    result_reference = identity_complete_idempotency.result_reference,
    response_snapshot = identity_complete_idempotency.response_snapshot,
    completed_at = now()
  where user_id = current_user_id
    and identity_idempotency_keys.operation = identity_complete_idempotency.operation
    and identity_idempotency_keys.idempotency_key = identity_complete_idempotency.idempotency_key
  returning * into row_value;

  if row_value.idempotency_key is null then
    raise exception 'idempotency key not claimed' using errcode = 'P0002';
  end if;
  return row_value;
end;
$$;

create or replace function public.identity_check_rate_limit(
  p_operation text,
  max_attempts integer default 20,
  window_seconds integer default 60
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  current_user_id uuid := auth.uid();
  window_start timestamptz;
  attempts integer;
begin
  if current_user_id is null then
    raise exception 'authenticated user required' using errcode = '28000';
  end if;
  window_start := to_timestamp(floor(extract(epoch from now()) / window_seconds) * window_seconds);
  insert into public.identity_rate_limits(user_id, operation, window_started_at, attempt_count)
  values (current_user_id, p_operation, window_start, 1)
  on conflict (user_id, operation, window_started_at)
  do update set attempt_count = public.identity_rate_limits.attempt_count + 1
  returning attempt_count into attempts;

  if attempts > max_attempts then
    raise exception 'rate limit exceeded' using errcode = 'P0001';
  end if;
  return jsonb_build_object('allowed', true, 'attempts', attempts, 'retryAfterSeconds', window_seconds);
end;
$$;

create or replace function public.identity_server_confirm_document(
  verification_id uuid,
  authenticated_user_id uuid,
  side text,
  storage_path text,
  mime_type text,
  byte_size integer,
  sha256_hash text,
  document_id text,
  idempotency_key text,
  payload_hash text
)
returns public.identity_documents
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  verification public.identity_verifications;
  existing_same public.identity_documents;
  idem public.identity_idempotency_keys;
  replaced public.identity_documents;
  confirmed public.identity_documents;
begin
  if authenticated_user_id is null then
    raise exception 'verified user required' using errcode = '28000';
  end if;
  if side not in ('front', 'back') then
    raise exception 'invalid document side' using errcode = '22023';
  end if;
  if document_id is null or document_id = '' then
    raise exception 'document id required' using errcode = '22023';
  end if;

  select * into verification
  from public.identity_verifications
  where id = verification_id and user_id = authenticated_user_id
  for update;

  if verification.id is null then
    raise exception 'verification not found' using errcode = 'P0002';
  end if;
  if (side = 'front' and verification.status not in ('document_front_required', 'document_review_required'))
    or (side = 'back' and verification.status not in ('document_back_required', 'document_review_required')) then
    raise exception 'invalid verification state' using errcode = 'P0001';
  end if;
  if storage_path <> authenticated_user_id::text || '/' || verification_id::text || '/' || side || '-' || lower(sha256_hash) || '.' ||
    (case mime_type when 'image/png' then 'png' when 'image/webp' then 'webp' else 'jpg' end) then
    raise exception 'unexpected storage path' using errcode = '22023';
  end if;
  if byte_size < 10240 or byte_size > 6291456 then
    raise exception 'invalid byte size' using errcode = '22023';
  end if;
  if mime_type not in ('image/jpeg', 'image/png', 'image/webp') then
    raise exception 'invalid mime type' using errcode = '22023';
  end if;
  if lower(sha256_hash) !~ '^[a-f0-9]{64}$' then
    raise exception 'invalid hash' using errcode = '22023';
  end if;

  insert into public.identity_idempotency_keys(
    user_id,
    operation,
    idempotency_key,
    payload_hash,
    verification_id,
    status,
    started_at,
    expires_at
  )
  values (
    authenticated_user_id,
    'confirm_document',
    identity_server_confirm_document.idempotency_key,
    identity_server_confirm_document.payload_hash,
    identity_server_confirm_document.verification_id,
    'started',
    now(),
    now() + interval '24 hours'
  )
  on conflict on constraint identity_idempotency_keys_pkey do nothing;

  select * into idem
  from public.identity_idempotency_keys
  where user_id = authenticated_user_id
    and operation = 'confirm_document'
    and identity_idempotency_keys.idempotency_key = identity_server_confirm_document.idempotency_key
  for update;

  if idem.payload_hash is distinct from identity_server_confirm_document.payload_hash then
    raise exception 'idempotency payload mismatch' using errcode = '22023';
  end if;
  if idem.status = 'completed' and idem.result_reference is not null then
    select * into existing_same
    from public.identity_documents
    where id = idem.result_reference;
    if existing_same.id is not null then
      return existing_same;
    end if;
  end if;

  select * into existing_same
  from public.identity_documents
  where identity_documents.verification_id = identity_server_confirm_document.verification_id
    and identity_documents.side = identity_server_confirm_document.side
    and identity_documents.sha256_hash = lower(identity_server_confirm_document.sha256_hash)
    and lifecycle_status = 'draft'
  limit 1;

  if existing_same.id is not null then
    update public.identity_idempotency_keys
    set status = 'completed',
        result_type = 'identity_document',
        result_reference = existing_same.id,
        response_snapshot = jsonb_build_object('documentId', existing_same.id),
        completed_at = now()
    where user_id = authenticated_user_id
      and operation = 'confirm_document'
      and identity_idempotency_keys.idempotency_key = identity_server_confirm_document.idempotency_key;
    return existing_same;
  end if;

  if exists (
    select 1
    from public.identity_documents
    where identity_documents.verification_id = identity_server_confirm_document.verification_id
      and identity_documents.sha256_hash = lower(identity_server_confirm_document.sha256_hash)
      and identity_documents.side <> identity_server_confirm_document.side
      and lifecycle_status <> 'deleted'
  ) then
    raise exception 'front and back documents must differ' using errcode = '23505';
  end if;

  update public.identity_documents
  set lifecycle_status = 'pending_deletion',
      cleanup_status = 'storage_delete_pending',
      cleanup_requested_at = now()
  where identity_documents.verification_id = identity_server_confirm_document.verification_id
    and identity_documents.side = identity_server_confirm_document.side
    and lifecycle_status = 'draft'
  returning * into replaced;

  insert into public.identity_documents(
    id,
    verification_id,
    user_id,
    side,
    storage_path,
    mime_type,
    byte_size,
    sha256_hash,
    upload_status,
    lifecycle_status,
    confirmed_at
  )
  values (
    document_id::uuid,
    verification_id,
    authenticated_user_id,
    side,
    storage_path,
    mime_type,
    byte_size,
    lower(sha256_hash),
    'confirmed',
    'draft',
    now()
  )
  returning * into confirmed;

  update public.identity_verifications
  set status = case when side = 'front' then 'document_back_required' else 'document_review_required' end,
      current_step = case when side = 'front' then 'document_back' else 'document_review' end,
      updated_at = now()
  where id = verification_id;

  update public.identity_idempotency_keys
  set status = 'completed',
      result_type = 'identity_document',
      result_reference = confirmed.id,
      response_snapshot = jsonb_build_object(
        'documentId', confirmed.id,
        'cleanupPath', replaced.storage_path
      ),
      completed_at = now()
  where user_id = authenticated_user_id
    and operation = 'confirm_document'
    and identity_idempotency_keys.idempotency_key = identity_server_confirm_document.idempotency_key;

  return confirmed;
end;
$$;

create or replace function public.identity_record_consent(
  verification_id uuid,
  consent_version text,
  policy_version text,
  document_processing boolean,
  ocr_processing boolean,
  biometric_processing boolean,
  liveness_processing boolean,
  face_comparison boolean,
  manual_review boolean,
  retention_policy boolean,
  idempotency_key text,
  payload_hash text
)
returns public.identity_verifications
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  verification public.identity_verifications;
begin
  select * into verification
  from public.identity_verifications
  where id = verification_id and user_id = auth.uid()
  for update;

  if verification.id is null then
    raise exception 'verification not found' using errcode = 'P0002';
  end if;
  if verification.status <> 'consent_required' then
    raise exception 'consent not allowed in current state' using errcode = 'P0001';
  end if;
  if not (document_processing and ocr_processing and biometric_processing and liveness_processing and face_comparison and manual_review and retention_policy) then
    raise exception 'all consent flags are required' using errcode = '22023';
  end if;
  if (select public.identity_current_provider_availability()) <> 'configured' then
    raise exception 'provider unavailable' using errcode = 'P0001';
  end if;
  if not exists (
    select 1
    from public.identity_provider_config config
    where config.provider_key = verification.provider_key
      and config.availability = 'configured'
      and config.consent_version = identity_record_consent.consent_version
      and config.policy_version = identity_record_consent.policy_version
  ) then
    raise exception 'approved policy required' using errcode = 'P0001';
  end if;

  perform public.identity_claim_idempotency('consent', idempotency_key, payload_hash, verification_id);

  insert into public.identity_consents(
    verification_id,
    user_id,
    consent_version,
    policy_version,
    document_processing,
    ocr_processing,
    biometric_processing,
    liveness_processing,
    face_comparison,
    manual_review,
    retention_policy,
    payload_hash
  )
  values (
    verification_id,
    auth.uid(),
    consent_version,
    policy_version,
    document_processing,
    ocr_processing,
    biometric_processing,
    liveness_processing,
    face_comparison,
    manual_review,
    retention_policy,
    payload_hash
  );

  update public.identity_verifications
  set consent_version = identity_record_consent.consent_version,
      consented_at = now(),
      status = 'document_front_required',
      current_step = 'document_front',
      updated_at = now()
  where id = verification_id
  returning * into verification;

  perform public.identity_complete_idempotency(
    'consent',
    idempotency_key,
    'identity_verification',
    verification.id,
    jsonb_build_object('verificationId', verification.id)
  );

  return verification;
end;
$$;

create or replace function public.identity_delete_draft_document(
  verification_id uuid,
  side text,
  idempotency_key text,
  payload_hash text
)
returns text
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  verification public.identity_verifications;
  document public.identity_documents;
begin
  if side not in ('front', 'back') then
    raise exception 'invalid side' using errcode = '22023';
  end if;
  select * into verification
  from public.identity_verifications
  where id = verification_id and user_id = auth.uid()
  for update;
  if verification.id is null then
    raise exception 'verification not found' using errcode = 'P0002';
  end if;
  if verification.status not in ('document_front_required', 'document_back_required', 'document_review_required', 'technical_failure', 'provider_unavailable') then
    raise exception 'document deletion not allowed' using errcode = 'P0001';
  end if;

  perform public.identity_claim_idempotency('delete_document', idempotency_key, payload_hash, verification_id);

  select * into document
  from public.identity_documents
  where identity_documents.verification_id = identity_delete_draft_document.verification_id
    and identity_documents.user_id = auth.uid()
    and identity_documents.side = identity_delete_draft_document.side
    and identity_documents.lifecycle_status = 'draft'
  order by created_at desc
  limit 1
  for update;

  if document.id is null then
    perform public.identity_complete_idempotency('delete_document', idempotency_key, 'identity_document', null, jsonb_build_object('deleted', true));
    return '';
  end if;

  update public.identity_documents
  set lifecycle_status = 'pending_deletion',
      cleanup_status = 'storage_delete_pending',
      cleanup_requested_at = now()
  where id = document.id;

  perform public.identity_complete_idempotency('delete_document', idempotency_key, 'identity_document', document.id, jsonb_build_object('documentId', document.id));
  return document.storage_path;
end;
$$;

create or replace function public.identity_mark_document_cleanup_done(storage_path text)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  update public.identity_documents
  set lifecycle_status = 'deleted',
      cleanup_status = 'metadata_deleted',
      cleanup_completed_at = now()
  where identity_documents.storage_path = identity_mark_document_cleanup_done.storage_path
    and lifecycle_status = 'pending_deletion';
end;
$$;

revoke all on function public.identity_claim_idempotency(text, text, text, uuid) from public, anon, authenticated;
grant execute on function public.identity_claim_idempotency(text, text, text, uuid) to authenticated;

revoke all on function public.identity_complete_idempotency(text, text, text, uuid, jsonb, text) from public, anon, authenticated;
grant execute on function public.identity_complete_idempotency(text, text, text, uuid, jsonb, text) to authenticated;

revoke all on function public.identity_check_rate_limit(text, integer, integer) from public, anon, authenticated;
grant execute on function public.identity_check_rate_limit(text, integer, integer) to authenticated;

revoke all on function public.identity_server_confirm_document(uuid, uuid, text, text, text, integer, text, text, text, text) from public, anon, authenticated;
grant execute on function public.identity_server_confirm_document(uuid, uuid, text, text, text, integer, text, text, text, text) to service_role;

revoke all on function public.identity_mark_document_cleanup_done(text) from public, anon, authenticated;
grant execute on function public.identity_mark_document_cleanup_done(text) to service_role;

drop function if exists public.identity_record_consent(uuid, text, text, text, text);

revoke all on function public.identity_record_consent(uuid, text, text, boolean, boolean, boolean, boolean, boolean, boolean, boolean, text, text) from public, anon, authenticated;
grant execute on function public.identity_record_consent(uuid, text, text, boolean, boolean, boolean, boolean, boolean, boolean, boolean, text, text) to authenticated;
