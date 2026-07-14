set check_function_bodies = off;

revoke all on function public.identity_complete_document_delete(uuid, text, text) from public, anon, authenticated;
revoke all on function public.identity_mark_document_cleanup_failed(text, text) from public, anon, authenticated;
revoke all on function public.identity_mark_document_cleanup_done(text) from public, anon, authenticated;
grant execute on function public.identity_mark_document_cleanup_done(text) to service_role;

drop function if exists public.identity_delete_draft_document(uuid, text, text, text);

create or replace function public.identity_delete_draft_document(
  verification_id uuid,
  side text,
  idempotency_key text,
  payload_hash text
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  current_user_id uuid := auth.uid();
  verification public.identity_verifications;
  document public.identity_documents;
  idem public.identity_idempotency_keys;
  snapshot jsonb;
begin
  if current_user_id is null then
    raise exception 'authenticated user required' using errcode = '28000';
  end if;
  if side not in ('front', 'back') then
    raise exception 'invalid side' using errcode = '22023';
  end if;
  if nullif(trim(idempotency_key), '') is null or nullif(trim(payload_hash), '') is null then
    raise exception 'idempotency inputs required' using errcode = '22023';
  end if;

  select * into verification
  from public.identity_verifications
  where id = identity_delete_draft_document.verification_id
    and user_id = current_user_id
  for update;

  if verification.id is null then
    raise exception 'verification not found' using errcode = 'P0002';
  end if;
  if verification.status not in ('document_front_required', 'document_back_required', 'document_review_required', 'technical_failure', 'provider_unavailable') then
    raise exception 'document deletion not allowed' using errcode = 'P0001';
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
    'delete_document',
    identity_delete_draft_document.idempotency_key,
    identity_delete_draft_document.payload_hash,
    identity_delete_draft_document.verification_id,
    'started',
    now(),
    now() + interval '24 hours'
  )
  on conflict on constraint identity_idempotency_keys_pkey do nothing;

  select * into idem
  from public.identity_idempotency_keys
  where user_id = current_user_id
    and operation = 'delete_document'
    and identity_idempotency_keys.idempotency_key = identity_delete_draft_document.idempotency_key
  for update;

  if idem.payload_hash is distinct from identity_delete_draft_document.payload_hash
    or idem.verification_id is distinct from identity_delete_draft_document.verification_id then
    raise exception 'idempotency payload mismatch' using errcode = '22023';
  end if;

  if idem.status = 'completed' and idem.response_snapshot is not null then
    return idem.response_snapshot;
  end if;

  select * into document
  from public.identity_documents
  where identity_documents.verification_id = identity_delete_draft_document.verification_id
    and identity_documents.user_id = current_user_id
    and identity_documents.side = identity_delete_draft_document.side
    and identity_documents.lifecycle_status in ('draft', 'pending_deletion', 'cleanup_failed')
  order by
    case identity_documents.lifecycle_status
      when 'pending_deletion' then 0
      when 'cleanup_failed' then 1
      else 2
    end,
    created_at desc
  limit 1
  for update;

  if document.id is null then
    snapshot := jsonb_build_object(
      'deleted',
      true,
      'idempotent',
      true,
      'storagePath',
      null,
      'side',
      identity_delete_draft_document.side
    );
    update public.identity_idempotency_keys
    set status = 'completed',
        result_type = 'identity_document',
        response_snapshot = snapshot,
        completed_at = now()
    where user_id = current_user_id
      and operation = 'delete_document'
      and identity_idempotency_keys.idempotency_key = identity_delete_draft_document.idempotency_key;
    return snapshot;
  end if;

  if idem.response_snapshot ? 'side'
    and idem.response_snapshot ->> 'side' <> identity_delete_draft_document.side then
    raise exception 'idempotency payload mismatch' using errcode = '22023';
  end if;

  update public.identity_documents
  set lifecycle_status = 'pending_deletion',
      cleanup_status = 'storage_delete_pending',
      cleanup_requested_at = coalesce(cleanup_requested_at, now())
  where id = document.id
  returning * into document;

  snapshot := jsonb_build_object(
    'deleted',
    false,
    'documentId',
    document.id,
    'storagePath',
    document.storage_path,
    'side',
    document.side
  );

  update public.identity_idempotency_keys
  set status = 'started',
      result_type = 'identity_document',
      result_reference = document.id,
      response_snapshot = snapshot
  where user_id = current_user_id
    and operation = 'delete_document'
    and identity_idempotency_keys.idempotency_key = identity_delete_draft_document.idempotency_key;

  return snapshot;
end;
$$;

create or replace function public.identity_mark_document_cleanup_done(
  p_user_id uuid,
  p_verification_id uuid,
  p_side text,
  p_storage_path text,
  p_idempotency_key text
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  document public.identity_documents;
begin
  if p_user_id is null or p_verification_id is null then
    raise exception 'cleanup ownership required' using errcode = '22023';
  end if;
  if p_side not in ('front', 'back') then
    raise exception 'invalid side' using errcode = '22023';
  end if;

  select * into document
  from public.identity_documents
  where user_id = p_user_id
    and verification_id = p_verification_id
    and side = p_side
    and storage_path = p_storage_path
    and lifecycle_status = 'pending_deletion'
    and cleanup_status in ('storage_delete_pending', 'cleanup_failed')
  for update;

  if document.id is null then
    raise exception 'cleanup document not found' using errcode = 'P0002';
  end if;

  update public.identity_documents
  set lifecycle_status = 'deleted',
      cleanup_status = 'metadata_deleted',
      cleanup_completed_at = now(),
      upload_status = 'deleted'
  where id = document.id;

  update public.identity_idempotency_keys
  set status = 'completed',
      result_type = 'identity_document',
      result_reference = document.id,
      response_snapshot = jsonb_build_object(
        'deleted',
        true,
        'documentId',
        document.id,
        'storagePath',
        document.storage_path,
        'side',
        document.side
      ),
      completed_at = now()
  where user_id = p_user_id
    and operation = 'delete_document'
    and idempotency_key = p_idempotency_key
    and verification_id = p_verification_id;
end;
$$;

create or replace function public.identity_mark_document_cleanup_failed(
  p_user_id uuid,
  p_verification_id uuid,
  p_side text,
  p_storage_path text,
  p_idempotency_key text
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  document public.identity_documents;
begin
  if p_user_id is null or p_verification_id is null then
    raise exception 'cleanup ownership required' using errcode = '22023';
  end if;
  if p_side not in ('front', 'back') then
    raise exception 'invalid side' using errcode = '22023';
  end if;

  select * into document
  from public.identity_documents
  where user_id = p_user_id
    and verification_id = p_verification_id
    and side = p_side
    and storage_path = p_storage_path
    and lifecycle_status in ('pending_deletion', 'cleanup_failed')
  for update;

  if document.id is null then
    raise exception 'cleanup document not found' using errcode = 'P0002';
  end if;

  update public.identity_documents
  set lifecycle_status = 'cleanup_failed',
      cleanup_status = 'cleanup_failed'
  where id = document.id;

  update public.identity_idempotency_keys
  set status = 'failed_retryable',
      result_type = 'identity_document',
      result_reference = document.id,
      response_snapshot = jsonb_build_object(
        'deleted',
        false,
        'retryable',
        true,
        'documentId',
        document.id,
        'storagePath',
        document.storage_path,
        'side',
        document.side
      )
  where user_id = p_user_id
    and operation = 'delete_document'
    and idempotency_key = p_idempotency_key
    and verification_id = p_verification_id;
end;
$$;

create or replace function public.identity_complete_document_delete(
  p_user_id uuid,
  p_verification_id uuid,
  p_side text,
  p_idempotency_key text,
  p_document_id uuid
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  update public.identity_idempotency_keys
  set status = 'completed',
      result_type = 'identity_document',
      result_reference = p_document_id,
      completed_at = now(),
      response_snapshot = jsonb_build_object(
        'deleted',
        true,
        'documentId',
        p_document_id,
        'side',
        p_side
      )
  where user_id = p_user_id
    and operation = 'delete_document'
    and idempotency_key = p_idempotency_key
    and verification_id = p_verification_id;
end;
$$;

create or replace function public.identity_mark_document_cleanup_done(storage_path text)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  raise exception 'cleanup ownership required for %', storage_path
    using errcode = '28000';
end;
$$;

revoke all on function public.identity_delete_draft_document(uuid, text, text, text) from public, anon;
grant execute on function public.identity_delete_draft_document(uuid, text, text, text) to authenticated;

revoke all on function public.identity_complete_document_delete(uuid, text, text) from public, anon, authenticated;
revoke all on function public.identity_mark_document_cleanup_failed(text, text) from public, anon, authenticated;
revoke all on function public.identity_mark_document_cleanup_done(text) from public, anon, authenticated;

revoke all on function public.identity_complete_document_delete(uuid, uuid, text, text, uuid) from public, anon, authenticated;
grant execute on function public.identity_complete_document_delete(uuid, uuid, text, text, uuid) to service_role;

revoke all on function public.identity_mark_document_cleanup_failed(uuid, uuid, text, text, text) from public, anon, authenticated;
grant execute on function public.identity_mark_document_cleanup_failed(uuid, uuid, text, text, text) to service_role;

revoke all on function public.identity_mark_document_cleanup_done(uuid, uuid, text, text, text) from public, anon, authenticated;
grant execute on function public.identity_mark_document_cleanup_done(uuid, uuid, text, text, text) to service_role;
