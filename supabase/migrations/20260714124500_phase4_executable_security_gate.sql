set check_function_bodies = off;

create extension if not exists pgcrypto with schema extensions;

revoke all on function public.identity_claim_idempotency(text, text, text, uuid) from public, anon, authenticated;
grant execute on function public.identity_claim_idempotency(text, text, text, uuid) to service_role;

revoke all on function public.identity_complete_idempotency(text, text, text, uuid, jsonb, text) from public, anon, authenticated;
grant execute on function public.identity_complete_idempotency(text, text, text, uuid, jsonb, text) to service_role;

revoke all on function public.identity_apply_trusted_decision(uuid, text, text) from public, anon, authenticated;
grant execute on function public.identity_apply_trusted_decision(uuid, text, text) to service_role;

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
  current_user_id uuid := auth.uid();
  verification public.identity_verifications;
  idem public.identity_idempotency_keys;
begin
  if current_user_id is null then
    raise exception 'authenticated user required' using errcode = '28000';
  end if;

  select * into verification
  from public.identity_verifications
  where id = verification_id and user_id = current_user_id
  for update;

  if verification.id is null then
    raise exception 'verification not found' using errcode = 'P0002';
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
    'consent',
    idempotency_key,
    payload_hash,
    verification_id,
    'started',
    now(),
    now() + interval '24 hours'
  )
  on conflict on constraint identity_idempotency_keys_pkey do nothing;

  select * into idem
  from public.identity_idempotency_keys
  where user_id = current_user_id
    and operation = 'consent'
    and identity_idempotency_keys.idempotency_key = identity_record_consent.idempotency_key
  for update;

  if idem.payload_hash is distinct from identity_record_consent.payload_hash then
    raise exception 'idempotency payload mismatch' using errcode = '22023';
  end if;

  if idem.status = 'completed' and idem.result_reference = verification_id then
    return verification;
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
    current_user_id,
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

  update public.identity_idempotency_keys
  set status = 'completed',
      result_type = 'identity_verification',
      result_reference = verification.id,
      response_snapshot = jsonb_build_object('verificationId', verification.id),
      completed_at = now()
  where user_id = current_user_id
    and operation = 'consent'
    and identity_idempotency_keys.idempotency_key = identity_record_consent.idempotency_key;

  return verification;
end;
$$;

create or replace function public.identity_submit_documents(
  verification_id uuid,
  idempotency_key text
)
returns public.identity_verifications
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  current_user_id uuid := auth.uid();
  current_row public.identity_verifications;
  idem public.identity_idempotency_keys;
  payload_hash text;
  front_count integer;
  back_count integer;
begin
  if current_user_id is null then
    raise exception 'authenticated user required' using errcode = '28000';
  end if;
  if nullif(trim(idempotency_key), '') is null then
    raise exception 'idempotency key required' using errcode = '22023';
  end if;
  payload_hash := encode(
    extensions.digest(convert_to(verification_id::text, 'UTF8'), 'sha256'),
    'hex'
  );

  select * into current_row
  from public.identity_verifications
  where id = identity_submit_documents.verification_id and user_id = current_user_id
  for update;

  if current_row.id is null then
    raise exception 'verification not found' using errcode = 'P0002';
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
    'submit_documents',
    idempotency_key,
    payload_hash,
    verification_id,
    'started',
    now(),
    now() + interval '24 hours'
  )
  on conflict on constraint identity_idempotency_keys_pkey do nothing;

  select * into idem
  from public.identity_idempotency_keys
  where user_id = current_user_id
    and operation = 'submit_documents'
    and identity_idempotency_keys.idempotency_key = identity_submit_documents.idempotency_key
  for update;

  if idem.payload_hash is distinct from payload_hash then
    raise exception 'idempotency payload mismatch' using errcode = '22023';
  end if;
  if idem.status = 'completed' and idem.result_reference = verification_id then
    return current_row;
  end if;

  select count(*) into front_count
  from public.identity_documents
  where identity_documents.verification_id = identity_submit_documents.verification_id
    and side = 'front'
    and lifecycle_status = 'draft';
  select count(*) into back_count
  from public.identity_documents
  where identity_documents.verification_id = identity_submit_documents.verification_id
    and side = 'back'
    and lifecycle_status = 'draft';
  if front_count <> 1 or back_count <> 1 then
    raise exception 'both document sides are required' using errcode = 'P0001';
  end if;

  update public.identity_documents
  set lifecycle_status = 'submitted'
  where identity_documents.verification_id = identity_submit_documents.verification_id
    and lifecycle_status = 'draft';

  update public.identity_verifications
  set status = case when provider_availability = 'configured' then 'ocr_processing' else 'provider_unavailable' end,
      current_step = case when provider_availability = 'configured' then 'ocr_processing' else 'provider_unavailable' end,
      documents_submitted_at = now(),
      updated_at = now()
  where id = identity_submit_documents.verification_id
  returning * into current_row;

  update public.identity_idempotency_keys
  set status = 'completed',
      result_type = 'identity_verification',
      result_reference = current_row.id,
      response_snapshot = jsonb_build_object('verificationId', current_row.id),
      completed_at = now()
  where user_id = current_user_id
    and operation = 'submit_documents'
    and identity_idempotency_keys.idempotency_key = identity_submit_documents.idempotency_key;

  return current_row;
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

  insert into public.identity_idempotency_keys(user_id, operation, idempotency_key, payload_hash, verification_id, status, started_at, expires_at)
  values (auth.uid(), 'delete_document', idempotency_key, payload_hash, verification_id, 'started', now(), now() + interval '24 hours')
  on conflict on constraint identity_idempotency_keys_pkey do nothing;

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
    return '';
  end if;

  update public.identity_documents
  set lifecycle_status = 'pending_deletion',
      cleanup_status = 'storage_delete_pending',
      cleanup_requested_at = now()
  where id = document.id;

  return document.storage_path;
end;
$$;

create or replace function public.identity_complete_document_delete(
  verification_id uuid,
  side text,
  idempotency_key text
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if auth.uid() is null then
    raise exception 'authenticated user required' using errcode = '28000';
  end if;
  update public.identity_idempotency_keys
  set status = 'completed',
      result_type = 'identity_document',
      completed_at = now(),
      response_snapshot = jsonb_build_object(
        'deleted',
        true,
        'side',
        identity_complete_document_delete.side
      )
  where user_id = auth.uid()
    and operation = 'delete_document'
    and identity_idempotency_keys.idempotency_key = identity_complete_document_delete.idempotency_key
    and identity_idempotency_keys.verification_id = identity_complete_document_delete.verification_id;
end;
$$;

create or replace function public.identity_mark_document_cleanup_failed(
  storage_path text,
  idempotency_key text
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  update public.identity_documents
  set lifecycle_status = 'cleanup_failed',
      cleanup_status = 'cleanup_failed'
  where identity_documents.storage_path = identity_mark_document_cleanup_failed.storage_path
    and user_id = auth.uid()
    and lifecycle_status = 'pending_deletion';

  update public.identity_idempotency_keys
  set status = 'failed_retryable'
  where user_id = auth.uid()
    and operation = 'delete_document'
    and identity_idempotency_keys.idempotency_key = identity_mark_document_cleanup_failed.idempotency_key;
end;
$$;

revoke all on function public.identity_record_consent(uuid, text, text, boolean, boolean, boolean, boolean, boolean, boolean, boolean, text, text) from public, anon;
grant execute on function public.identity_record_consent(uuid, text, text, boolean, boolean, boolean, boolean, boolean, boolean, boolean, text, text) to authenticated;

revoke all on function public.identity_submit_documents(uuid, text) from public, anon;
grant execute on function public.identity_submit_documents(uuid, text) to authenticated;

revoke all on function public.identity_delete_draft_document(uuid, text, text, text) from public, anon;
grant execute on function public.identity_delete_draft_document(uuid, text, text, text) to authenticated;

revoke all on function public.identity_complete_document_delete(uuid, text, text) from public, anon;
grant execute on function public.identity_complete_document_delete(uuid, text, text) to authenticated;

revoke all on function public.identity_mark_document_cleanup_failed(text, text) from public, anon;
grant execute on function public.identity_mark_document_cleanup_failed(text, text) to authenticated;
