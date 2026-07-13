alter table public.profiles
  add column if not exists avatar_path text,
  add column if not exists bio text;

alter table public.profiles
  drop constraint if exists profiles_bio_length,
  add constraint profiles_bio_length check (bio is null or char_length(trim(bio)) <= 280);

grant update (full_name, preferred_locale, theme_mode, avatar_path, bio)
on public.profiles to authenticated;

create table if not exists public.user_private_data (
  user_id uuid primary key references auth.users(id) on delete cascade,
  deletion_request_status text not null default 'none'
    check (deletion_request_status in ('none', 'requested', 'processing', 'cancelled', 'completed')),
  deletion_requested_at timestamptz,
  deletion_cancelled_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.user_settings (
  user_id uuid primary key references auth.users(id) on delete cascade,
  preferred_contact_channel text not null default 'email'
    check (preferred_contact_channel in ('email', 'in_app', 'none')),
  product_updates_enabled boolean not null default true,
  marketing_enabled boolean not null default false,
  reduce_motion boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.user_devices (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  installation_id_hash text not null,
  device_label text not null default 'Spotter device',
  platform text not null default 'unknown',
  os_version text not null default '',
  app_version text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  last_seen_at timestamptz not null default now(),
  revoked_at timestamptz,
  unique (user_id, installation_id_hash),
  check (char_length(installation_id_hash) between 43 and 128),
  check (char_length(device_label) between 1 and 60),
  check (char_length(platform) between 1 and 40),
  check (char_length(os_version) <= 120),
  check (char_length(app_version) <= 40)
);

create table if not exists public.saved_places (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  label text not null check (char_length(trim(label)) between 1 and 60),
  address_line text not null check (char_length(trim(address_line)) between 1 and 160),
  city text not null check (char_length(trim(city)) between 1 and 80),
  governorate text not null check (char_length(trim(governorate)) between 1 and 80),
  country_code text not null default 'EG' check (country_code ~ '^[A-Z]{2}$'),
  notes text check (notes is null or char_length(trim(notes)) <= 240),
  is_default boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create unique index if not exists saved_places_one_default_per_user
on public.saved_places(user_id)
where is_default;

create unique index if not exists saved_places_no_duplicate_manual_entry
on public.saved_places(user_id, lower(trim(label)), lower(trim(address_line)), lower(trim(city)));

drop trigger if exists set_user_private_data_updated_at on public.user_private_data;
create trigger set_user_private_data_updated_at
before update on public.user_private_data
for each row execute function public.set_updated_at();

drop trigger if exists set_user_settings_updated_at on public.user_settings;
create trigger set_user_settings_updated_at
before update on public.user_settings
for each row execute function public.set_updated_at();

drop trigger if exists set_user_devices_updated_at on public.user_devices;
create trigger set_user_devices_updated_at
before update on public.user_devices
for each row execute function public.set_updated_at();

drop trigger if exists set_saved_places_updated_at on public.saved_places;
create trigger set_saved_places_updated_at
before update on public.saved_places
for each row execute function public.set_updated_at();

alter table public.user_private_data enable row level security;
alter table public.user_settings enable row level security;
alter table public.user_devices enable row level security;
alter table public.saved_places enable row level security;

drop policy if exists "user_private_data_select_own" on public.user_private_data;
create policy "user_private_data_select_own"
on public.user_private_data for select to authenticated
using (auth.uid() = user_id);

drop policy if exists "user_settings_select_own" on public.user_settings;
create policy "user_settings_select_own"
on public.user_settings for select to authenticated
using (auth.uid() = user_id);

drop policy if exists "user_settings_upsert_own" on public.user_settings;
create policy "user_settings_upsert_own"
on public.user_settings for all to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists "user_devices_select_own" on public.user_devices;
create policy "user_devices_select_own"
on public.user_devices for select to authenticated
using (auth.uid() = user_id);

drop policy if exists "user_devices_insert_own" on public.user_devices;
drop policy if exists "user_devices_update_own_safe" on public.user_devices;

drop policy if exists "saved_places_owner_all" on public.saved_places;
create policy "saved_places_owner_all"
on public.saved_places for all to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

create or replace function public.ensure_profile_private_rows()
returns trigger
language plpgsql
security definer
set search_path = public, auth
as $$
begin
  insert into public.user_private_data(user_id) values (new.id)
  on conflict (user_id) do nothing;
  insert into public.user_settings(user_id) values (new.id)
  on conflict (user_id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_profile_private_rows on public.profiles;
create trigger on_profile_private_rows
after insert on public.profiles
for each row execute function public.ensure_profile_private_rows();

insert into public.user_private_data(user_id)
select id from public.profiles
on conflict (user_id) do nothing;

insert into public.user_settings(user_id)
select id from public.profiles
on conflict (user_id) do nothing;

create or replace function public.set_default_saved_place(target_place_id uuid)
returns public.saved_places
language plpgsql
security definer
set search_path = public
as $$
declare
  owner_id uuid;
  updated_place public.saved_places;
begin
  if auth.uid() is null then
    raise exception 'authentication required' using errcode = '28000';
  end if;
  select user_id into owner_id
  from public.saved_places
  where id = target_place_id and user_id = auth.uid();

  if owner_id is null then
    raise exception 'saved place not found' using errcode = 'P0002';
  end if;

  update public.saved_places
  set is_default = false
  where user_id = owner_id and id <> target_place_id;

  update public.saved_places
  set is_default = true
  where id = target_place_id and user_id = owner_id
  returning * into updated_place;

  return updated_place;
end;
$$;

create or replace function public.limit_saved_places()
returns trigger
language plpgsql
security invoker
set search_path = public
as $$
begin
  if (
    select count(*)
    from public.saved_places
    where user_id = new.user_id
  ) >= 20 then
    raise exception 'saved place limit reached' using errcode = 'P0001';
  end if;
  return new;
end;
$$;

drop trigger if exists enforce_saved_places_limit on public.saved_places;
create trigger enforce_saved_places_limit
before insert on public.saved_places
for each row execute function public.limit_saved_places();

create or replace function public.create_saved_place(
  place_label text,
  place_address_line text,
  place_city text,
  place_governorate text,
  place_country_code text default 'EG',
  place_notes text default null,
  make_default boolean default false
)
returns public.saved_places
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  owner_id uuid := auth.uid();
  created_place public.saved_places;
begin
  if owner_id is null then
    raise exception 'authentication required' using errcode = '28000';
  end if;

  perform pg_advisory_xact_lock(hashtext(owner_id::text || ':saved_places'));

  if (select count(*) from public.saved_places where user_id = owner_id) >= 20 then
    raise exception 'saved place limit reached' using errcode = 'P0001';
  end if;

  if make_default then
    update public.saved_places set is_default = false where user_id = owner_id;
  end if;

  insert into public.saved_places(
    user_id, label, address_line, city, governorate, country_code, notes, is_default
  )
  values (
    owner_id,
    trim(place_label),
    trim(place_address_line),
    trim(place_city),
    trim(place_governorate),
    upper(trim(coalesce(place_country_code, 'EG'))),
    nullif(trim(coalesce(place_notes, '')), ''),
    make_default
  )
  returning * into created_place;

  return created_place;
end;
$$;

create or replace function public.update_saved_place(
  target_place_id uuid,
  place_label text,
  place_address_line text,
  place_city text,
  place_governorate text,
  place_country_code text default 'EG',
  place_notes text default null,
  make_default boolean default false
)
returns public.saved_places
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  owner_id uuid := auth.uid();
  updated_place public.saved_places;
begin
  if owner_id is null then
    raise exception 'authentication required' using errcode = '28000';
  end if;

  if make_default then
    perform pg_advisory_xact_lock(hashtext(owner_id::text || ':saved_places'));
    update public.saved_places
    set is_default = false
    where user_id = owner_id and id <> target_place_id;
  end if;

  update public.saved_places
  set
    label = trim(place_label),
    address_line = trim(place_address_line),
    city = trim(place_city),
    governorate = trim(place_governorate),
    country_code = upper(trim(coalesce(place_country_code, 'EG'))),
    notes = nullif(trim(coalesce(place_notes, '')), ''),
    is_default = make_default
  where id = target_place_id and user_id = owner_id
  returning * into updated_place;

  if updated_place.id is null then
    raise exception 'saved place not found' using errcode = 'P0002';
  end if;

  return updated_place;
end;
$$;

create or replace function public.register_current_device(
  installation_hash text,
  safe_label text,
  platform_name text,
  platform_version text,
  application_version text
)
returns public.user_devices
language plpgsql
security definer
set search_path = public
as $$
declare
  device public.user_devices;
begin
  if auth.uid() is null then
    raise exception 'authentication required' using errcode = '28000';
  end if;
  insert into public.user_devices(
    user_id,
    installation_id_hash,
    device_label,
    platform,
    os_version,
    app_version,
    last_seen_at
  )
  values (
    auth.uid(),
    installation_hash,
    left(coalesce(nullif(trim(safe_label), ''), 'Spotter device'), 60),
    left(coalesce(platform_name, 'unknown'), 40),
    left(coalesce(platform_version, ''), 120),
    left(coalesce(application_version, ''), 40),
    now()
  )
  on conflict (user_id, installation_id_hash)
  do update set
    last_seen_at = case
      when public.user_devices.revoked_at is null then now()
      else public.user_devices.last_seen_at
    end,
    platform = excluded.platform,
    os_version = excluded.os_version,
    app_version = excluded.app_version
  returning * into device;

  return device;
end;
$$;

create or replace function public.rename_current_device(
  current_installation_hash text,
  safe_label text
)
returns public.user_devices
language plpgsql
security definer
set search_path = public
as $$
declare
  device public.user_devices;
begin
  if auth.uid() is null then
    raise exception 'authentication required' using errcode = '28000';
  end if;
  update public.user_devices
  set device_label = left(coalesce(nullif(trim(safe_label), ''), 'Spotter device'), 60)
  where user_id = auth.uid()
    and installation_id_hash = current_installation_hash
    and revoked_at is null
  returning * into device;

  if device.id is null then
    raise exception 'device not found or revoked' using errcode = 'P0002';
  end if;

  return device;
end;
$$;

create or replace function public.revoke_user_device(target_device_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'authentication required' using errcode = '28000';
  end if;
  update public.user_devices
  set revoked_at = coalesce(revoked_at, now())
  where id = target_device_id and user_id = auth.uid();
end;
$$;

create or replace function public.revoke_other_devices(current_installation_hash text)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'authentication required' using errcode = '28000';
  end if;
  update public.user_devices
  set revoked_at = coalesce(revoked_at, now())
  where user_id = auth.uid()
    and installation_id_hash <> current_installation_hash
    and revoked_at is null;
end;
$$;

create or replace function public.request_account_deletion()
returns public.user_private_data
language plpgsql
security definer
set search_path = public
as $$
declare
  private_row public.user_private_data;
begin
  if auth.uid() is null then
    raise exception 'authentication required' using errcode = '28000';
  end if;
  insert into public.user_private_data(
    user_id,
    deletion_request_status,
    deletion_requested_at
  )
  values (auth.uid(), 'requested', now())
  on conflict (user_id)
  do update set
    deletion_request_status = case
      when public.user_private_data.deletion_request_status in ('requested', 'processing')
        then public.user_private_data.deletion_request_status
      else 'requested'
    end,
    deletion_requested_at = coalesce(public.user_private_data.deletion_requested_at, now()),
    deletion_cancelled_at = null
  returning * into private_row;

  return private_row;
end;
$$;

create or replace function public.cancel_account_deletion_request()
returns public.user_private_data
language plpgsql
security definer
set search_path = public
as $$
declare
  private_row public.user_private_data;
begin
  if auth.uid() is null then
    raise exception 'authentication required' using errcode = '28000';
  end if;
  update public.user_private_data
  set
    deletion_request_status = 'cancelled',
    deletion_cancelled_at = now()
  where user_id = auth.uid()
    and deletion_request_status = 'requested'
  returning * into private_row;

  if private_row.user_id is null then
    raise exception 'request cannot be cancelled' using errcode = 'P0001';
  end if;

  return private_row;
end;
$$;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'profile-avatars',
  'profile-avatars',
  false,
  2097152,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update set
  public = false,
  file_size_limit = 2097152,
  allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp'];

drop policy if exists "profile_avatars_owner_select" on storage.objects;
create policy "profile_avatars_owner_select"
on storage.objects for select to authenticated
using (
  bucket_id = 'profile-avatars'
  and auth.uid()::text = (storage.foldername(name))[1]
);

drop policy if exists "profile_avatars_owner_insert" on storage.objects;
create policy "profile_avatars_owner_insert"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'profile-avatars'
  and auth.uid()::text = (storage.foldername(name))[1]
);

drop policy if exists "profile_avatars_owner_update" on storage.objects;
create policy "profile_avatars_owner_update"
on storage.objects for update to authenticated
using (
  bucket_id = 'profile-avatars'
  and auth.uid()::text = (storage.foldername(name))[1]
)
with check (
  bucket_id = 'profile-avatars'
  and auth.uid()::text = (storage.foldername(name))[1]
);

drop policy if exists "profile_avatars_owner_delete" on storage.objects;
create policy "profile_avatars_owner_delete"
on storage.objects for delete to authenticated
using (
  bucket_id = 'profile-avatars'
  and auth.uid()::text = (storage.foldername(name))[1]
);

revoke all on public.user_private_data from anon;
revoke all on public.user_settings from anon;
revoke all on public.user_devices from anon;
revoke all on public.saved_places from anon;
grant select on public.user_private_data to authenticated;
grant select, insert, update on public.user_settings to authenticated;
grant select on public.user_devices to authenticated;
grant select, delete on public.saved_places to authenticated;
revoke all on function public.ensure_profile_private_rows() from public;
revoke all on function public.ensure_profile_private_rows() from anon;
revoke all on function public.ensure_profile_private_rows() from authenticated;
revoke all on function public.limit_saved_places() from public;
revoke all on function public.limit_saved_places() from anon;
revoke all on function public.limit_saved_places() from authenticated;
revoke all on function public.set_default_saved_place(uuid) from public;
revoke all on function public.set_default_saved_place(uuid) from anon;
revoke all on function public.create_saved_place(text, text, text, text, text, text, boolean) from public;
revoke all on function public.create_saved_place(text, text, text, text, text, text, boolean) from anon;
revoke all on function public.update_saved_place(uuid, text, text, text, text, text, text, boolean) from public;
revoke all on function public.update_saved_place(uuid, text, text, text, text, text, text, boolean) from anon;
revoke all on function public.register_current_device(text, text, text, text, text) from public;
revoke all on function public.register_current_device(text, text, text, text, text) from anon;
revoke all on function public.rename_current_device(text, text) from public;
revoke all on function public.rename_current_device(text, text) from anon;
revoke all on function public.revoke_user_device(uuid) from public;
revoke all on function public.revoke_user_device(uuid) from anon;
revoke all on function public.revoke_other_devices(text) from public;
revoke all on function public.revoke_other_devices(text) from anon;
revoke all on function public.request_account_deletion() from public;
revoke all on function public.request_account_deletion() from anon;
revoke all on function public.cancel_account_deletion_request() from public;
revoke all on function public.cancel_account_deletion_request() from anon;
grant execute on function public.set_default_saved_place(uuid) to authenticated;
grant execute on function public.create_saved_place(text, text, text, text, text, text, boolean) to authenticated;
grant execute on function public.update_saved_place(uuid, text, text, text, text, text, text, boolean) to authenticated;
grant execute on function public.register_current_device(text, text, text, text, text) to authenticated;
grant execute on function public.rename_current_device(text, text) to authenticated;
grant execute on function public.revoke_user_device(uuid) to authenticated;
grant execute on function public.revoke_other_devices(text) to authenticated;
grant execute on function public.request_account_deletion() to authenticated;
grant execute on function public.cancel_account_deletion_request() to authenticated;

comment on table public.user_private_data is
  'Private account-management state. It intentionally excludes KYC data.';
comment on table public.user_settings is
  'Unified account preferences that are not local first-frame hydration state.';
comment on table public.user_devices is
  'Spotter installation records. Stores one-way installation hashes, never tokens or hardware identifiers.';
comment on table public.saved_places is
  'Manual saved places for Phase 3. No coordinates, geocoding, maps, or permissions.';
