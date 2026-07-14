create table if not exists public.identity_provider_config (
  provider_key text primary key,
  availability text not null check (availability in ('configured', 'unavailable')),
  consent_version text,
  policy_version text,
  retention_policy_version text,
  verification_expiry_interval interval,
  configured_at timestamptz,
  updated_at timestamptz not null default now(),
  check (
    availability = 'unavailable'
    or (
      consent_version is not null
      and policy_version is not null
      and retention_policy_version is not null
    )
  )
);

insert into public.identity_provider_config(provider_key, availability)
values ('production', 'unavailable')
on conflict (provider_key) do nothing;

alter table public.identity_idempotency_keys
  add column if not exists payload_hash text,
  add column if not exists result_reference uuid,
  add column if not exists status text not null default 'completed',
  add column if not exists expires_at timestamptz not null default (now() + interval '24 hours');

alter table public.identity_provider_events
  add column if not exists event_hash text,
  add column if not exists event_timestamp timestamptz,
  add column if not exists event_type text,
  add column if not exists redacted_metadata jsonb not null default '{}'::jsonb,
  add column if not exists status text not null default 'received',
  add column if not exists conflict_reason text;

create table if not exists public.identity_transition_audit (
  id uuid primary key default gen_random_uuid(),
  verification_id uuid not null references public.identity_verifications(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  from_status text not null,
  to_status text not null,
  actor text not null check (actor in ('server', 'provider', 'system', 'user')),
  safe_reason text,
  created_at timestamptz not null default now()
);

alter table public.identity_transition_audit enable row level security;
revoke all on public.identity_transition_audit from anon, authenticated;

drop policy if exists "identity_documents_owner_insert" on storage.objects;
drop policy if exists "identity_documents_owner_delete_draft" on storage.objects;
drop policy if exists "identity_documents_owner_select" on storage.objects;

revoke all on function public.identity_confirm_document(uuid, text, text, integer, text, text) from public, anon, authenticated;

create or replace function public.identity_confirm_document(
  verification_id uuid,
  side text,
  mime_type text,
  byte_size integer,
  sha256_hash text,
  idempotency_key text
)
returns public.identity_documents
language plpgsql
security definer
set search_path = public, auth
as $$
begin
  if verification_id is null
    or side is null
    or mime_type is null
    or byte_size is null
    or sha256_hash is null
    or idempotency_key is null then
    raise exception 'server-only document confirmation required' using errcode = '42501';
  end if;
  raise exception 'server-only document confirmation required' using errcode = '42501';
end;
$$;

revoke all on function public.identity_confirm_document(uuid, text, text, integer, text, text) from public, anon, authenticated;

create or replace function public.identity_current_provider_availability()
returns text
language sql
stable
set search_path = public
as $$
  select availability
  from public.identity_provider_config
  where provider_key = 'production'
$$;

create or replace function public.identity_current_policy()
returns public.identity_provider_config
language sql
stable
set search_path = public
as $$
  select *
  from public.identity_provider_config
  where provider_key = 'production'
$$;

create or replace function public.identity_allowed_transition(from_status text, to_status text, actor text)
returns boolean
language sql
immutable
set search_path = public
as $$
  select case
    when from_status = to_status then true
    when from_status in ('verified', 'rejected', 'expired', 'cancelled') then false
    when actor = 'user' and from_status in (
      'consent_required',
      'document_front_required',
      'document_back_required',
      'document_review_required',
      'technical_failure',
      'provider_unavailable'
    ) and to_status = 'cancelled' then true
    when actor in ('server', 'provider', 'system') and from_status = 'face_match_processing' and to_status = 'submitted' then true
    when actor in ('server', 'provider', 'system') and from_status = 'submitted' and to_status in ('pending_manual_review', 'verified', 'rejected') then true
    when actor in ('server', 'provider', 'system') and from_status = 'pending_manual_review' and to_status in ('verified', 'rejected', 'resubmission_required') then true
    when actor = 'system' and from_status = 'verified' and to_status = 'expired' then true
    else false
  end;
$$;

create or replace function public.identity_record_idempotency(
  operation text,
  idempotency_key text,
  payload_hash text,
  verification_id uuid
)
returns public.identity_idempotency_keys
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  existing public.identity_idempotency_keys;
  inserted public.identity_idempotency_keys;
begin
  if nullif(trim(idempotency_key), '') is null then
    raise exception 'idempotency key required' using errcode = '22023';
  end if;
  if payload_hash is null or payload_hash !~ '^[a-f0-9]{64}$' then
    raise exception 'payload hash required' using errcode = '22023';
  end if;

  select * into existing
  from public.identity_idempotency_keys
  where user_id = auth.uid()
    and identity_idempotency_keys.operation = identity_record_idempotency.operation
    and identity_idempotency_keys.idempotency_key = identity_record_idempotency.idempotency_key
  for update;

  if existing.idempotency_key is not null then
    if existing.payload_hash is distinct from identity_record_idempotency.payload_hash then
      raise exception 'idempotency payload mismatch' using errcode = '22023';
    end if;
    return existing;
  end if;

  insert into public.identity_idempotency_keys(
    user_id,
    operation,
    idempotency_key,
    payload_hash,
    verification_id,
    result_reference
  )
  values (
    auth.uid(),
    operation,
    idempotency_key,
    payload_hash,
    verification_id,
    verification_id
  )
  returning * into inserted;
  return inserted;
end;
$$;

create or replace function public.identity_record_consent(
  verification_id uuid,
  consent_version text,
  policy_version text,
  idempotency_key text,
  payload_hash text default repeat('0', 64)
)
returns public.identity_verifications
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  current_row public.identity_verifications;
  provider_policy public.identity_provider_config;
begin
  perform public.identity_assert_active_user();
  perform public.identity_record_idempotency('consent', idempotency_key, payload_hash, verification_id);
  select * into provider_policy from public.identity_current_policy();
  if provider_policy.availability <> 'configured' then
    raise exception 'provider unavailable' using errcode = 'P0001';
  end if;
  if consent_version is distinct from provider_policy.consent_version
    or policy_version is distinct from provider_policy.policy_version then
    raise exception 'unapproved consent policy' using errcode = '22023';
  end if;

  select * into current_row
  from public.identity_verifications
  where id = identity_record_consent.verification_id and user_id = auth.uid()
  for update;
  if current_row.id is null then
    raise exception 'verification not found' using errcode = 'P0002';
  end if;
  if current_row.status not in ('consent_required', 'draft') then
    raise exception 'invalid transition' using errcode = 'P0001';
  end if;

  update public.identity_verifications
  set
    status = 'document_front_required',
    current_step = 'document_front',
    consent_version = identity_record_consent.consent_version,
    policy_version = identity_record_consent.policy_version,
    retention_policy_version = provider_policy.retention_policy_version,
    consented_at = now()
  where id = identity_record_consent.verification_id
  returning * into current_row;
  return current_row;
end;
$$;

create or replace function public.identity_server_confirm_document(
  verification_id uuid,
  side text,
  storage_path text,
  mime_type text,
  byte_size integer,
  sha256_hash text,
  idempotency_key text,
  payload_hash text
)
returns public.identity_documents
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  current_row public.identity_verifications;
  existing_same_hash public.identity_documents;
  document public.identity_documents;
  next_status text;
  expected_extension text;
begin
  perform public.identity_assert_active_user();
  perform public.identity_record_idempotency('confirm_document', idempotency_key, payload_hash, verification_id);
  if identity_server_confirm_document.side not in ('front', 'back') then
    raise exception 'invalid document side' using errcode = '22023';
  end if;
  expected_extension := case mime_type
    when 'image/png' then 'png'
    when 'image/webp' then 'webp'
    else 'jpg'
  end;
  if storage_path <> auth.uid()::text || '/' || verification_id::text || '/' || side || '-' || lower(sha256_hash) || '.' || expected_extension then
    raise exception 'invalid storage path' using errcode = '22023';
  end if;

  select * into current_row
  from public.identity_verifications
  where id = identity_server_confirm_document.verification_id and user_id = auth.uid()
  for update;
  if current_row.id is null then
    raise exception 'verification not found' using errcode = 'P0002';
  end if;
  if current_row.status = 'provider_unavailable' then
    raise exception 'provider unavailable' using errcode = 'P0001';
  end if;
  if side = 'front' and current_row.status not in ('document_front_required', 'document_review_required') then
    raise exception 'invalid transition' using errcode = 'P0001';
  end if;
  if side = 'back' and current_row.status not in ('document_back_required', 'document_review_required') then
    raise exception 'invalid transition' using errcode = 'P0001';
  end if;

  select * into existing_same_hash
  from public.identity_documents
  where identity_documents.verification_id = identity_server_confirm_document.verification_id
    and identity_documents.sha256_hash = lower(identity_server_confirm_document.sha256_hash)
    and identity_documents.side <> identity_server_confirm_document.side
    and identity_documents.upload_status <> 'deleted'
  limit 1;
  if existing_same_hash.id is not null then
    raise exception 'duplicate document hash' using errcode = '23505';
  end if;

  insert into public.identity_documents(
    verification_id,
    user_id,
    side,
    storage_path,
    mime_type,
    byte_size,
    sha256_hash,
    upload_status,
    confirmed_at
  )
  values (
    identity_server_confirm_document.verification_id,
    auth.uid(),
    identity_server_confirm_document.side,
    identity_server_confirm_document.storage_path,
    identity_server_confirm_document.mime_type,
    identity_server_confirm_document.byte_size,
    lower(identity_server_confirm_document.sha256_hash),
    'confirmed',
    now()
  )
  on conflict on constraint identity_documents_verification_id_side_key do update
  set storage_path = excluded.storage_path,
      mime_type = excluded.mime_type,
      byte_size = excluded.byte_size,
      sha256_hash = excluded.sha256_hash,
      upload_status = 'confirmed',
      confirmed_at = now()
  where public.identity_documents.upload_status <> 'confirmed'
     or public.identity_documents.created_at = public.identity_documents.updated_at
  returning * into document;

  if document.id is null then
    raise exception 'submitted document cannot be replaced' using errcode = 'P0001';
  end if;

  next_status := case when side = 'front' then 'document_back_required' else 'document_review_required' end;
  update public.identity_verifications
  set status = next_status,
      current_step = public.identity_step_for_status(next_status)
  where id = identity_server_confirm_document.verification_id
    and status in ('document_front_required', 'document_back_required', 'document_review_required')
  returning * into current_row;
  return document;
end;
$$;

create or replace function public.identity_cancel_draft(
  verification_id uuid,
  idempotency_key text default null,
  payload_hash text default repeat('0', 64)
)
returns public.identity_verifications
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  current_row public.identity_verifications;
begin
  perform public.identity_assert_active_user();
  if idempotency_key is not null then
    perform public.identity_record_idempotency('cancel', idempotency_key, payload_hash, verification_id);
  end if;
  select * into current_row
  from public.identity_verifications
  where id = identity_cancel_draft.verification_id and user_id = auth.uid()
  for update;
  if current_row.id is null then
    raise exception 'verification not found' using errcode = 'P0002';
  end if;
  if current_row.status not in (
    'consent_required',
    'document_front_required',
    'document_back_required',
    'document_review_required',
    'technical_failure',
    'provider_unavailable'
  ) then
    raise exception 'cancellation not allowed from current state' using errcode = 'P0001';
  end if;

  update public.identity_verifications
  set status = 'cancelled',
      current_step = 'status',
      deletion_status = 'requested'
  where id = identity_cancel_draft.verification_id
  returning * into current_row;

  update public.identity_documents
  set upload_status = 'deleted'
  where identity_documents.verification_id = identity_cancel_draft.verification_id
    and identity_documents.upload_status <> 'confirmed';

  insert into public.execution_eligibility(user_id, status, verification_id)
  values (auth.uid(), 'not_started', current_row.id)
  on conflict (user_id) do update
  set status = 'not_started',
      verification_id = excluded.verification_id,
      updated_at = now();

  return current_row;
end;
$$;

create or replace function public.identity_apply_trusted_decision(
  verification_id uuid,
  next_status text,
  safe_rejection_code text default null
)
returns public.identity_verifications
language plpgsql
security definer
set search_path = public
as $$
declare
  current_row public.identity_verifications;
  previous_status text;
  eligibility_status text;
  provider_policy public.identity_provider_config;
begin
  select * into provider_policy from public.identity_current_policy();
  select * into current_row
  from public.identity_verifications
  where id = verification_id
  for update;
  if current_row.id is null then
    raise exception 'verification not found' using errcode = 'P0002';
  end if;
  previous_status := current_row.status;
  if not public.identity_allowed_transition(previous_status, next_status, 'server') then
    raise exception 'invalid trusted decision' using errcode = 'P0001';
  end if;

  update public.identity_verifications
  set status = next_status,
      current_step = public.identity_step_for_status(next_status),
      rejection_code = case when next_status = 'rejected' then safe_rejection_code else null end,
      decided_at = case when next_status in ('verified', 'rejected') then now() else decided_at end,
      expires_at = case
        when next_status = 'verified' and provider_policy.verification_expiry_interval is not null
          then now() + provider_policy.verification_expiry_interval
        else expires_at
      end
  where id = verification_id
  returning * into current_row;

  insert into public.identity_transition_audit(
    verification_id,
    user_id,
    from_status,
    to_status,
    actor,
    safe_reason
  )
  values (
    current_row.id,
    current_row.user_id,
    previous_status,
    next_status,
    'server',
    safe_rejection_code
  );

  eligibility_status := case next_status
    when 'verified' then 'verified'
    when 'rejected' then 'rejected'
    when 'expired' then 'expired'
    else 'pending_review'
  end;
  insert into public.execution_eligibility(user_id, status, verification_id, reason, expires_at)
  values (current_row.user_id, eligibility_status, current_row.id, safe_rejection_code, current_row.expires_at)
  on conflict (user_id) do update
  set status = excluded.status,
      verification_id = excluded.verification_id,
      reason = excluded.reason,
      expires_at = excluded.expires_at,
      updated_at = now();
  update public.profiles
  set execution_eligibility_status = eligibility_status
  where id = current_row.user_id;
  return current_row;
end;
$$;

revoke all on public.identity_provider_config from anon, authenticated;
revoke all on function public.identity_current_policy() from public, anon, authenticated;
revoke all on function public.identity_allowed_transition(text, text, text) from public, anon, authenticated;
revoke all on function public.identity_record_idempotency(text, text, text, uuid) from public, anon, authenticated;
revoke all on function public.identity_server_confirm_document(uuid, text, text, text, integer, text, text, text) from public, anon, authenticated;
revoke all on function public.identity_record_consent(uuid, text, text, text, text) from public, anon;
revoke all on function public.identity_cancel_draft(uuid, text, text) from public, anon;

grant execute on function public.identity_record_consent(uuid, text, text, text, text) to authenticated;
grant execute on function public.identity_cancel_draft(uuid, text, text) to authenticated;

create or replace function public.identity_delete_draft_document(
  verification_id uuid,
  side text,
  idempotency_key text,
  payload_hash text
)
returns text
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  current_row public.identity_verifications;
  document_row public.identity_documents;
begin
  perform public.identity_assert_active_user();
  perform public.identity_record_idempotency('delete_document', idempotency_key, payload_hash, verification_id);
  select * into current_row
  from public.identity_verifications
  where id = identity_delete_draft_document.verification_id
    and user_id = auth.uid()
  for update;
  if current_row.id is null then
    raise exception 'verification not found' using errcode = 'P0002';
  end if;
  if current_row.status not in (
    'document_front_required',
    'document_back_required',
    'document_review_required',
    'technical_failure'
  ) then
    raise exception 'document deletion not allowed' using errcode = 'P0001';
  end if;

  update public.identity_documents
  set upload_status = 'deleted'
  where identity_documents.verification_id = identity_delete_draft_document.verification_id
    and identity_documents.side = identity_delete_draft_document.side
    and identity_documents.user_id = auth.uid()
    and identity_documents.upload_status <> 'deleted'
  returning * into document_row;

  if document_row.id is null then
    raise exception 'document not found' using errcode = 'P0002';
  end if;
  return document_row.storage_path;
end;
$$;

revoke all on function public.identity_delete_draft_document(uuid, text, text, text) from public, anon;
grant execute on function public.identity_delete_draft_document(uuid, text, text, text) to authenticated;
