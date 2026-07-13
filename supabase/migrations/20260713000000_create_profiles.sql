create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null check (char_length(trim(full_name)) between 2 and 120),
  preferred_locale text check (preferred_locale in ('en', 'ar')),
  theme_mode text check (theme_mode in ('system', 'light', 'dark')),
  account_status text not null default 'active'
    check (account_status in ('active', 'disabled', 'restricted')),
  execution_eligibility_status text not null default 'not_started'
    check (
      execution_eligibility_status in (
        'not_started',
        'incomplete',
        'pending_review',
        'verified',
        'requires_update',
        'temporarily_restricted',
        'rejected',
        'expired'
      )
    ),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

create or replace function public.set_updated_at()
returns trigger
language plpgsql
security invoker
set search_path = public
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists set_profiles_updated_at on public.profiles;
create trigger set_profiles_updated_at
before update on public.profiles
for each row execute function public.set_updated_at();

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  metadata_full_name text;
  sanitized_full_name text;
begin
  metadata_full_name := coalesce(new.raw_user_meta_data ->> 'full_name', '');
  sanitized_full_name := nullif(trim(regexp_replace(metadata_full_name, '\s+', ' ', 'g')), '');

  if sanitized_full_name is null or char_length(sanitized_full_name) < 2 then
    sanitized_full_name := 'Spotter User';
  end if;

  insert into public.profiles (
    id,
    full_name,
    preferred_locale,
    theme_mode,
    account_status,
    execution_eligibility_status
  )
  values (
    new.id,
    left(sanitized_full_name, 120),
    null,
    'system',
    'active',
    'not_started'
  )
  on conflict (id) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

drop policy if exists "profiles_select_own" on public.profiles;
create policy "profiles_select_own"
on public.profiles
for select
to authenticated
using (auth.uid() = id);

drop policy if exists "profiles_update_own_safe_fields" on public.profiles;
create policy "profiles_update_own_safe_fields"
on public.profiles
for update
to authenticated
using (auth.uid() = id)
with check (
  auth.uid() = id
  and account_status = (select p.account_status from public.profiles p where p.id = auth.uid())
  and execution_eligibility_status = (
    select p.execution_eligibility_status from public.profiles p where p.id = auth.uid()
  )
);

revoke all on public.profiles from anon;
grant select, update (full_name, preferred_locale, theme_mode) on public.profiles to authenticated;

comment on table public.profiles is
  'Unified Spotter user profile. Account type and role columns are intentionally absent.';
