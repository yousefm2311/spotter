create table if not exists public.identity_verifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  attempt_number integer not null check (attempt_number > 0),
  status text not null check (status in (
    'not_started',
    'draft',
    'consent_required',
    'document_front_required',
    'document_back_required',
    'document_review_required',
    'uploading_documents',
    'ocr_processing',
    'data_review_required',
    'face_capture_required',
    'liveness_processing',
    'face_match_processing',
    'submitted',
    'pending_manual_review',
    'verified',
    'rejected',
    'resubmission_required',
    'expired',
    'cancelled',
    'provider_unavailable',
    'technical_failure'
  )),
  current_step text not null check (current_step in (
    'overview',
    'consent',
    'document_front',
    'document_back',
    'document_review',
    'ocr_processing',
    'data_review',
    'face_intro',
    'face_capture',
    'liveness',
    'submitting',
    'status',
    'resubmit',
    'expired',
    'provider_unavailable'
  )),
  document_type text not null default 'egyptian_national_id' check (document_type = 'egyptian_national_id'),
  country_code text not null default 'EG' check (country_code = 'EG'),
  provider_availability text not null default 'unavailable' check (provider_availability in ('configured', 'unavailable', 'test_only')),
  provider_key text,
  provider_case_reference text,
  consent_version text,
  consented_at timestamptz,
  policy_version text,
  rejection_code text check (
    rejection_code is null or rejection_code in (
      'document_unreadable',
      'document_expired',
      'data_mismatch',
      'unsupported_document',
      'face_mismatch',
      'liveness_failed',
      'duplicate_or_suspicious',
      'manual_review_needs_new_images',
      'generic_failure'
    )
  ),
  resubmission_reason text,
  provider_extracted_data jsonb not null default '{}'::jsonb,
  user_corrections jsonb not null default '[]'::jsonb,
  started_at timestamptz not null default now(),
  documents_submitted_at timestamptz,
  biometric_submitted_at timestamptz,
  submitted_at timestamptz,
  decided_at timestamptz,
  expires_at timestamptz,
  retention_policy_version text not null default 'identity-retention-policy-pending-v1',
  retain_until timestamptz,
  deletion_status text not null default 'none' check (deletion_status in ('none', 'requested', 'processing', 'completed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, attempt_number)
);

create unique index if not exists identity_verifications_one_active_per_user
on public.identity_verifications(user_id)
where status not in ('verified', 'rejected', 'expired', 'cancelled');

drop trigger if exists set_identity_verifications_updated_at on public.identity_verifications;
create trigger set_identity_verifications_updated_at
before update on public.identity_verifications
for each row execute function public.set_updated_at();

create table if not exists public.identity_documents (
  id uuid primary key default gen_random_uuid(),
  verification_id uuid not null references public.identity_verifications(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  side text not null check (side in ('front', 'back')),
  storage_bucket text not null default 'identity-documents',
  storage_path text not null,
  mime_type text not null check (mime_type in ('image/jpeg', 'image/png', 'image/webp')),
  byte_size integer not null check (byte_size > 0 and byte_size <= 6291456),
  sha256_hash text not null check (sha256_hash ~ '^[a-f0-9]{64}$'),
  upload_status text not null default 'confirmed' check (upload_status in ('pending', 'confirmed', 'deleted')),
  confirmed_at timestamptz,
  provider_document_reference text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (verification_id, side),
  unique (verification_id, sha256_hash)
);

drop trigger if exists set_identity_documents_updated_at on public.identity_documents;
create trigger set_identity_documents_updated_at
before update on public.identity_documents
for each row execute function public.set_updated_at();

create table if not exists public.execution_eligibility (
  user_id uuid primary key references auth.users(id) on delete cascade,
  status text not null default 'not_started' check (status in (
    'not_started',
    'incomplete',
    'pending_review',
    'verified',
    'requires_update',
    'temporarily_restricted',
    'rejected',
    'expired'
  )),
  verification_id uuid references public.identity_verifications(id) on delete set null,
  reason text,
  expires_at timestamptz,
  updated_at timestamptz not null default now()
);

drop trigger if exists set_execution_eligibility_updated_at on public.execution_eligibility;
create trigger set_execution_eligibility_updated_at
before update on public.execution_eligibility
for each row execute function public.set_updated_at();

create table if not exists public.risk_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete set null,
  verification_id uuid references public.identity_verifications(id) on delete set null,
  event_type text not null,
  safe_reason text,
  internal_payload jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create table if not exists public.identity_provider_events (
  id uuid primary key default gen_random_uuid(),
  provider_key text not null,
  provider_event_id text not null,
  verification_id uuid references public.identity_verifications(id) on delete set null,
  received_at timestamptz not null default now(),
  processed_at timestamptz,
  unique (provider_key, provider_event_id)
);

create table if not exists public.identity_idempotency_keys (
  user_id uuid not null references auth.users(id) on delete cascade,
  operation text not null,
  idempotency_key text not null,
  verification_id uuid references public.identity_verifications(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, operation, idempotency_key)
);

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'identity-documents',
  'identity-documents',
  false,
  6291456,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
set
  public = false,
  file_size_limit = 6291456,
  allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp'];

drop policy if exists "identity_documents_owner_select" on storage.objects;
create policy "identity_documents_owner_select"
on storage.objects for select to authenticated
using (
  bucket_id = 'identity-documents'
  and auth.uid()::text = (storage.foldername(name))[1]
);

drop policy if exists "identity_documents_owner_insert" on storage.objects;
create policy "identity_documents_owner_insert"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'identity-documents'
  and auth.uid()::text = (storage.foldername(name))[1]
);

drop policy if exists "identity_documents_owner_delete_draft" on storage.objects;
create policy "identity_documents_owner_delete_draft"
on storage.objects for delete to authenticated
using (
  bucket_id = 'identity-documents'
  and auth.uid()::text = (storage.foldername(name))[1]
);

alter table public.identity_verifications enable row level security;
alter table public.identity_documents enable row level security;
alter table public.execution_eligibility enable row level security;
alter table public.risk_events enable row level security;
alter table public.identity_provider_events enable row level security;
alter table public.identity_idempotency_keys enable row level security;

drop policy if exists identity_verifications_owner_select on public.identity_verifications;
create policy identity_verifications_owner_select
on public.identity_verifications for select to authenticated
using (auth.uid() = user_id);

drop policy if exists identity_documents_owner_select on public.identity_documents;
create policy identity_documents_owner_select
on public.identity_documents for select to authenticated
using (auth.uid() = user_id);

drop policy if exists execution_eligibility_owner_select on public.execution_eligibility;
create policy execution_eligibility_owner_select
on public.execution_eligibility for select to authenticated
using (auth.uid() = user_id);

revoke all on public.identity_verifications from anon;
revoke all on public.identity_documents from anon;
revoke all on public.execution_eligibility from anon;
revoke all on public.risk_events from anon, authenticated;
revoke all on public.identity_provider_events from anon, authenticated;
revoke all on public.identity_idempotency_keys from anon, authenticated;

grant select (
  id,
  user_id,
  attempt_number,
  status,
  current_step,
  document_type,
  country_code,
  provider_availability,
  consent_version,
  consented_at,
  rejection_code,
  started_at,
  expires_at,
  created_at,
  updated_at
) on public.identity_verifications to authenticated;
grant select (
  id,
  verification_id,
  side,
  mime_type,
  byte_size,
  sha256_hash,
  upload_status,
  confirmed_at,
  created_at,
  updated_at
) on public.identity_documents to authenticated;
grant select on public.execution_eligibility to authenticated;

create or replace function public.identity_current_provider_availability()
returns text
language sql
stable
set search_path = public
as $$
  select 'unavailable'::text;
$$;

create or replace function public.identity_step_for_status(next_status text)
returns text
language sql
immutable
set search_path = public
as $$
  select case next_status
    when 'consent_required' then 'consent'
    when 'document_front_required' then 'document_front'
    when 'document_back_required' then 'document_back'
    when 'document_review_required' then 'document_review'
    when 'uploading_documents' then 'ocr_processing'
    when 'ocr_processing' then 'ocr_processing'
    when 'data_review_required' then 'data_review'
    when 'face_capture_required' then 'face_intro'
    when 'liveness_processing' then 'liveness'
    when 'face_match_processing' then 'liveness'
    when 'resubmission_required' then 'resubmit'
    when 'expired' then 'expired'
    when 'provider_unavailable' then 'provider_unavailable'
    else 'status'
  end;
$$;

create or replace function public.identity_assert_active_user()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  profile_status text;
begin
  if auth.uid() is null then
    raise exception 'authentication required' using errcode = '28000';
  end if;
  select account_status into profile_status
  from public.profiles
  where id = auth.uid();
  if profile_status is distinct from 'active' then
    raise exception 'account is not active' using errcode = '42501';
  end if;
end;
$$;

create or replace function public.identity_start_verification(idempotency_key text)
returns public.identity_verifications
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  existing_key public.identity_idempotency_keys;
  existing_active public.identity_verifications;
  attempt integer;
  created public.identity_verifications;
  provider_state text;
  next_status text;
begin
  perform public.identity_assert_active_user();
  if nullif(trim(idempotency_key), '') is null then
    raise exception 'idempotency key required' using errcode = '22023';
  end if;

  select * into existing_key
  from public.identity_idempotency_keys
  where user_id = auth.uid()
    and operation = 'start'
    and identity_idempotency_keys.idempotency_key = identity_start_verification.idempotency_key;
  if existing_key.verification_id is not null then
    select * into created from public.identity_verifications where id = existing_key.verification_id;
    return created;
  end if;

  select * into existing_active
  from public.identity_verifications
  where user_id = auth.uid()
    and status not in ('verified', 'rejected', 'expired', 'cancelled')
  order by attempt_number desc
  limit 1;
  if existing_active.id is not null then
    return existing_active;
  end if;

  select coalesce(max(attempt_number), 0) + 1 into attempt
  from public.identity_verifications
  where user_id = auth.uid();
  provider_state := public.identity_current_provider_availability();
  next_status := case when provider_state = 'configured' then 'consent_required' else 'provider_unavailable' end;

  insert into public.identity_verifications(
    user_id,
    attempt_number,
    status,
    current_step,
    provider_availability
  )
  values (
    auth.uid(),
    attempt,
    next_status,
    public.identity_step_for_status(next_status),
    provider_state
  )
  returning * into created;

  insert into public.execution_eligibility(user_id, status, verification_id)
  values (auth.uid(), 'incomplete', created.id)
  on conflict (user_id) do update
  set status = 'incomplete',
      verification_id = excluded.verification_id,
      updated_at = now();

  insert into public.identity_idempotency_keys(user_id, operation, idempotency_key, verification_id)
  values (auth.uid(), 'start', idempotency_key, created.id);
  return created;
end;
$$;

create or replace function public.identity_record_consent(
  verification_id uuid,
  consent_version text,
  policy_version text,
  idempotency_key text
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
  if nullif(trim(idempotency_key), '') is null then
    raise exception 'idempotency key required' using errcode = '22023';
  end if;
  select * into current_row
  from public.identity_verifications
  where id = identity_record_consent.verification_id and user_id = auth.uid()
  for update;
  if current_row.id is null then
    raise exception 'verification not found' using errcode = 'P0002';
  end if;
  if current_row.status = 'provider_unavailable' then
    return current_row;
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
    consented_at = now()
  where id = identity_record_consent.verification_id
  returning * into current_row;
  return current_row;
end;
$$;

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
declare
  current_row public.identity_verifications;
  path text;
  document public.identity_documents;
  next_status text;
begin
  perform public.identity_assert_active_user();
  if nullif(trim(idempotency_key), '') is null then
    raise exception 'idempotency key required' using errcode = '22023';
  end if;
  if identity_confirm_document.side not in ('front', 'back') then
    raise exception 'invalid document side' using errcode = '22023';
  end if;
  select * into current_row
  from public.identity_verifications
  where id = identity_confirm_document.verification_id and user_id = auth.uid()
  for update;
  if current_row.id is null then
    raise exception 'verification not found' using errcode = 'P0002';
  end if;
  if current_row.status = 'provider_unavailable' then
    raise exception 'provider unavailable' using errcode = 'P0001';
  end if;
  path := auth.uid()::text || '/' || identity_confirm_document.verification_id::text || '/' || identity_confirm_document.side || '-' || identity_confirm_document.sha256_hash || '.jpg';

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
    identity_confirm_document.verification_id,
    auth.uid(),
    identity_confirm_document.side,
    path,
    identity_confirm_document.mime_type,
    identity_confirm_document.byte_size,
    lower(identity_confirm_document.sha256_hash),
    'confirmed',
    now()
  )
  on conflict (verification_id, side) do update
  set storage_path = excluded.storage_path,
      mime_type = excluded.mime_type,
      byte_size = excluded.byte_size,
      sha256_hash = excluded.sha256_hash,
      upload_status = 'confirmed',
      confirmed_at = now()
  returning * into document;

  next_status := case when identity_confirm_document.side = 'front' then 'document_back_required' else 'document_review_required' end;
  update public.identity_verifications
  set status = next_status,
      current_step = public.identity_step_for_status(next_status)
  where id = identity_confirm_document.verification_id
    and status in ('document_front_required', 'document_back_required', 'document_review_required')
  returning * into current_row;
  return document;
end;
$$;

create or replace function public.identity_submit_documents(
  verification_id uuid,
  idempotency_key text
)
returns public.identity_verifications
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  current_row public.identity_verifications;
  front_count integer;
  back_count integer;
begin
  perform public.identity_assert_active_user();
  if nullif(trim(idempotency_key), '') is null then
    raise exception 'idempotency key required' using errcode = '22023';
  end if;
  select * into current_row
  from public.identity_verifications
  where id = identity_submit_documents.verification_id and user_id = auth.uid()
  for update;
  if current_row.id is null then
    raise exception 'verification not found' using errcode = 'P0002';
  end if;
  select count(*) into front_count from public.identity_documents where identity_documents.verification_id = identity_submit_documents.verification_id and side = 'front';
  select count(*) into back_count from public.identity_documents where identity_documents.verification_id = identity_submit_documents.verification_id and side = 'back';
  if front_count <> 1 or back_count <> 1 then
    raise exception 'both document sides are required' using errcode = 'P0001';
  end if;
  update public.identity_verifications
  set status = case when provider_availability = 'configured' then 'ocr_processing' else 'provider_unavailable' end,
      current_step = case when provider_availability = 'configured' then 'ocr_processing' else 'provider_unavailable' end,
      documents_submitted_at = now()
  where id = identity_submit_documents.verification_id
  returning * into current_row;
  return current_row;
end;
$$;

create or replace function public.identity_provider_unavailable_action(
  verification_id uuid,
  idempotency_key text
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
  if nullif(trim(idempotency_key), '') is null then
    raise exception 'idempotency key required' using errcode = '22023';
  end if;
  select * into current_row
  from public.identity_verifications
  where id = identity_provider_unavailable_action.verification_id and user_id = auth.uid()
  for update;
  if current_row.id is null then
    raise exception 'verification not found' using errcode = 'P0002';
  end if;
  update public.identity_verifications
  set status = 'provider_unavailable',
      current_step = 'provider_unavailable',
      provider_availability = public.identity_current_provider_availability()
  where id = identity_provider_unavailable_action.verification_id
  returning * into current_row;
  return current_row;
end;
$$;

create or replace function public.identity_create_resubmission(
  verification_id uuid,
  idempotency_key text
)
returns public.identity_verifications
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  old_row public.identity_verifications;
begin
  perform public.identity_assert_active_user();
  select * into old_row
  from public.identity_verifications
  where id = verification_id and user_id = auth.uid()
  for update;
  if old_row.id is null then
    raise exception 'verification not found' using errcode = 'P0002';
  end if;
  if old_row.status not in ('rejected', 'resubmission_required', 'expired') then
    raise exception 'resubmission not allowed' using errcode = 'P0001';
  end if;
  return public.identity_start_verification(idempotency_key);
end;
$$;

create or replace function public.identity_cancel_draft(verification_id uuid)
returns public.identity_verifications
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  current_row public.identity_verifications;
begin
  perform public.identity_assert_active_user();
  update public.identity_verifications
  set status = 'cancelled',
      current_step = 'status'
  where id = verification_id
    and user_id = auth.uid()
    and status not in ('verified', 'rejected', 'expired')
  returning * into current_row;
  if current_row.id is null then
    raise exception 'verification not found' using errcode = 'P0002';
  end if;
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
  eligibility_status text;
begin
  if next_status not in ('verified', 'rejected', 'expired', 'pending_manual_review') then
    raise exception 'invalid trusted decision' using errcode = '22023';
  end if;
  update public.identity_verifications
  set status = next_status,
      current_step = public.identity_step_for_status(next_status),
      rejection_code = case when next_status = 'rejected' then safe_rejection_code else null end,
      decided_at = case when next_status in ('verified', 'rejected') then now() else decided_at end,
      expires_at = case when next_status = 'verified' then now() + interval '1 year' else expires_at end
  where id = verification_id
    and status not in ('verified', 'rejected', 'expired', 'cancelled')
  returning * into current_row;
  if current_row.id is null then
    raise exception 'verification not found' using errcode = 'P0002';
  end if;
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

revoke all on function public.identity_current_provider_availability() from public, anon, authenticated;
revoke all on function public.identity_step_for_status(text) from public, anon, authenticated;
revoke all on function public.identity_assert_active_user() from public, anon, authenticated;
revoke all on function public.identity_start_verification(text) from public, anon;
revoke all on function public.identity_record_consent(uuid, text, text, text) from public, anon;
revoke all on function public.identity_confirm_document(uuid, text, text, integer, text, text) from public, anon;
revoke all on function public.identity_submit_documents(uuid, text) from public, anon;
revoke all on function public.identity_provider_unavailable_action(uuid, text) from public, anon;
revoke all on function public.identity_create_resubmission(uuid, text) from public, anon;
revoke all on function public.identity_cancel_draft(uuid) from public, anon;
revoke all on function public.identity_apply_trusted_decision(uuid, text, text) from public, anon, authenticated;

grant execute on function public.identity_start_verification(text) to authenticated;
grant execute on function public.identity_record_consent(uuid, text, text, text) to authenticated;
grant execute on function public.identity_confirm_document(uuid, text, text, integer, text, text) to authenticated;
grant execute on function public.identity_submit_documents(uuid, text) to authenticated;
grant execute on function public.identity_provider_unavailable_action(uuid, text) to authenticated;
grant execute on function public.identity_create_resubmission(uuid, text) to authenticated;
grant execute on function public.identity_cancel_draft(uuid) to authenticated;

comment on table public.identity_verifications is
  'Phase 4 private identity verification state. It stores status and redacted review state, not public roles.';
comment on table public.identity_documents is
  'Private identity document metadata. Raw images live only in the private identity-documents bucket.';
comment on table public.risk_events is
  'Server-only risk audit events. Users cannot read detection internals.';
