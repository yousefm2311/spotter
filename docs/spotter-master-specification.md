# Spotter Master Specification

This file is the single canonical product reference for Spotter. Before
implementing or changing any Feature, read this file completely.

## Product Definition

Spotter is a field-task marketplace that connects a user who needs a person at
a specific place with another trusted nearby user who can go there and perform
the requested task. Spotter is not a traditional delivery app and is not a
traditional freelance marketplace.

## Unified Account Rule

Spotter has one normal account type only: `User`.

There are no separate requester, worker, driver, or role-based normal accounts.
The same account may request services and may perform services after completing
the required identity and eligibility checks. A user's relationship to a mission
is determined per mission with fields such as `creator_user_id` and
`executor_user_id`.

Execution eligibility is a verification status, not an account type. Users must
not be able to modify sensitive account or execution eligibility statuses from
the client.

## Mandatory Stack

- Flutter
- Dart
- GetX for routing, dependency injection, bindings, middleware, controllers,
  reactive presentation state, theme switching, locale switching, connectivity
  state, and authentication orchestration
- Supabase for authentication, database, RLS, and realtime where appropriate
- Clean Architecture
- Feature-first architecture
- Repository pattern
- Result pattern

GetX is forbidden inside the Domain layer. Supabase SDK calls are allowed only
inside Data Sources.

## Architecture Rules

Dependency direction:

```text
Presentation -> Domain
Data -> Domain
Domain -> no Flutter, no GetX, no Supabase
```

Each implemented Feature must include UI, business logic, domain contracts,
data sources, repository implementation, use cases, GetX controllers, bindings,
routes, validation, loading states, error states, offline behavior where
needed, localization, light and dark themes, RTL and LTR support, responsive
layout, accessibility, tests, documentation, migrations, RLS, and passing
quality checks.

No Feature may start before the current Feature passes its quality gate and the
user gives explicit approval.

## Project Prohibitions

Do not introduce:

- role tables for normal users
- account-type columns for normal users
- user-type columns for normal users
- separate requesting accounts
- separate performing accounts
- separate driving accounts
- separate normal-account permissions
- hardcoded secrets
- hardcoded user-facing text
- direct Supabase calls from pages, widgets, controllers, use cases, or Domain
- business logic inside widgets
- GetX objects inside Domain entities
- placeholder pages or placeholder logic
- fake production data
- task-marker comments, unfinished implementation errors, empty catch blocks,
  or commented-out dead code

## Foundation Requirements

Foundation provides configuration validation, dependency registration, GetX app
root, routing, middleware, theme, locale, global network status, local storage,
secure storage, Supabase initialization, logging/security abstractions, result
and failure types, testing support, and documentation.

Runtime configuration must be environment driven. Missing configuration must
show a clear configuration error and must not invent secrets.

## Authentication Requirements

Authentication includes:

- Sign up with full name, email, password, password confirmation, and terms
  consent
- No account type selection
- Email verification enforcement
- Sign-up success with `session == null` when Confirm Email is enabled
- Pending verification email state that does not require an active session
- Resend verification with cooldown
- Login with remember-me behavior that never stores passwords
- Unverified login handling without a signed-out event race
- Session restoration
- Forgot password with generic success response
- Password recovery deep link flow
- Reset password only with a valid recovery state
- Logout and sensitive local state cleanup
- Route protection for unauthenticated, unverified, verified, and recovery
  states

Authentication states include:

```text
initializing
unauthenticated
registration_awaiting_verification
authenticated_unverified
authenticated_verified
session_expired
configuration_error
password_recovery
offline_with_cached_session
```

## Supabase Database and RLS

The current Authentication scope creates only the `profiles` table:

```text
id uuid primary key references auth.users(id) on delete cascade
full_name text not null
preferred_locale text
theme_mode text
account_status text
execution_eligibility_status text
created_at timestamptz
updated_at timestamptz
```

The table intentionally has no user type, account type, role, requester flag,
or worker flag.

RLS rules:

- Authenticated users read only their own profile.
- Authenticated users update only safe profile fields.
- Sensitive account and execution eligibility statuses cannot be changed from
  the client.
- Anonymous users cannot read profiles.

## Deep Links

Development custom-scheme callbacks:

```text
spotter://auth/verify-email
spotter://auth/reset-password
```

These must be configured in Supabase Redirect URLs. Production HTTPS App Links
or Universal Links require a real production domain, association files, and
release signing before being claimed as production-ready.

## UI and Localization

The app supports English `en_US` and Arabic `ar_EG`. First launch uses a saved
locale when present, otherwise it resolves the device language to `ar_EG` or
`en_US`, with `en_US` as fallback for unsupported languages. Arabic must render
RTL and English must render LTR.

Theme supports light, dark, and system modes. Saved theme and locale must be
hydrated before the first app frame where practical to avoid visible flicker.

## Testing and CI

Every Feature must include unit, controller, widget, routing, middleware, and
repository/data tests appropriate to its risk. Tests must use fakes or safe test
configuration, not production projects.

Required local checks:

```bash
dart format --set-exit-if-changed .
flutter analyze
flutter test
flutter test --coverage
```

CI must run the same checks on pull requests targeting `main` and on pushes to
feature, fix, and refactor branches.

## Planned Phases

Phase 0: Foundation

Phase 1: Authentication

Phase 2: Splash and Onboarding

Phase 3: Unified Profile Foundation

Phase 4: KYC and Identity Verification

Phase 5: Unified Home

Phase 6: Availability

Phase 7: Maps and Places

Phase 8: Mission Creation

Phase 9: Matching and Offers

Phase 10: Payments and Wallet

Phase 11: Mission State Machine

Phase 12: Live Tracking

Phase 13: Check-In

Phase 14: Mission Room

Phase 15: Chat

Phase 16: Evidence

Phase 17: Notifications

Phase 18: Reviews and Trust

Phase 19: Unified Profile and Passport

Phase 20: Disputes

Phase 21: Safety

Phase 22: Fraud and Risk

Phase 23: Scheduled Missions

Phase 24: Route Missions

Phase 25: Business Workspaces

Phase 26: Home Care Future Scope

Only Phase 0 and Phase 1 are in the current implementation scope. Stop before
Onboarding and do not start any later phase without explicit approval.

## Future Data Model Reference

Future phases may add tables such as `user_private_data`, `user_settings`,
`user_devices`, `identity_verifications`, `identity_documents`,
`execution_eligibility`, `availability_sessions`, `availability_schedules`,
`work_areas`, `mission_types`, `missions`, `mission_participants`,
`mission_checklists`, `mission_evidence`, `mission_offers`,
`mission_status_events`, `mission_location_points`, `mission_checkins`,
`mission_messages`, `wallets`, `wallet_ledger_entries`, `payment_intents`,
`escrow_holds`, `refunds`, `withdrawals`, `notifications`,
`notification_preferences`, `reviews`, `trust_metrics`, `disputes`,
`support_tickets`, `risk_events`, `user_blocks`, `safety_incidents`,
`saved_places`, and `favorites`.

Do not create future tables before their Feature is approved and implemented.
