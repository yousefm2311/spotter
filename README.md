# Spotter

Spotter is a Flutter application foundation for a unified account marketplace
where the same user account can request services and perform services after
the required identity verification.

Before implementing or changing any Feature, read the entire
`docs/spotter-master-specification.md` file completely.

## Current Scope

Implemented scope stops at:

- Phase 0: project foundation
- Phase 1: authentication foundation
- Phase 2: native splash, launch orchestration, and onboarding

Unified profile, KYC, home, missions, wallet, notifications, and availability
are not implemented in this phase.

## Architecture

- Clean Architecture with feature-first modules
- GetX for routing, dependency injection, bindings, middleware, controllers,
  reactive UI state, theme switching, locale switching, and auth orchestration
- Supabase access isolated inside data sources
- Repository and result patterns for domain-facing operations
- Unified user account model with no requester, worker, role, or account type
  split

## Requirements

- Flutter 3.41.9 or newer stable
- Dart 3.11.5 or newer
- Supabase project for runtime authentication
- Android application ID and namespace: `com.yousefm2311.spotter`
- iOS bundle identifier: `com.yousefm2311.spotter`

## Runtime Configuration

Copy `.env.example` values into your deployment configuration. The app reads
configuration through Dart defines:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://your-project-ref.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=your-public-anon-key \
  --dart-define=DEEP_LINK_SCHEME=spotter \
  --dart-define=SPOTTER_EMAIL_VERIFICATION_REDIRECT_URL=spotter://auth/verify-email \
  --dart-define=SPOTTER_PASSWORD_RECOVERY_REDIRECT_URL=spotter://auth/reset-password
```

The app shows a configuration error screen when required values are missing.
Do not commit production secrets or private service keys.

## Deep Links

Development uses a custom URL scheme:

- Email verification: `spotter://auth/verify-email`
- Password recovery: `spotter://auth/reset-password`

Add both URLs to the Supabase Auth Redirect URLs allow list. Production can
move to HTTPS Universal Links or App Links only after the final production
domain, app signing, and hosted association files are configured.

Recommended environment names:

- Development: custom scheme values shown above
- Staging: staging HTTPS URLs after domain setup
- Production: production HTTPS URLs after domain and release signing setup

## CI

GitHub Actions runs Flutter quality checks on pull requests targeting `main`
and pushes to feature/fix/refactor branches:

```bash
flutter pub get
dart format --set-exit-if-changed .
flutter analyze
flutter test --coverage
```

## Supabase

Apply migrations from `supabase/migrations` to create the unified `profiles`
table, profile creation trigger, updated-at trigger, and RLS policies.

The `profiles` table intentionally has no account type, role, requester flag,
or worker flag. `execution_eligibility_status` tracks eligibility to perform
missions and is not a user type.

## Validation

Run:

```bash
dart format --set-exit-if-changed .
flutter analyze
flutter test
```
