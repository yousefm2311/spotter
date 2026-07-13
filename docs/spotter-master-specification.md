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

Only Phase 0, Phase 1, Phase 2, Phase 3, and the Phase 4 secure KYC
orchestration foundation are in the current implementation scope. Stop before
Phase 5 and do not start any later phase without explicit approval.

## Future Data Model Reference

Future phases may add tables such as `availability_sessions`,
`availability_schedules`, `work_areas`, `mission_types`, `missions`,
`mission_participants`,
`mission_checklists`, `mission_evidence`, `mission_offers`,
`mission_status_events`, `mission_location_points`, `mission_checkins`,
`mission_messages`, `wallets`, `wallet_ledger_entries`, `payment_intents`,
`escrow_holds`, `refunds`, `withdrawals`, `notifications`,
`notification_preferences`, `reviews`, `trust_metrics`, `disputes`,
`support_tickets`, `risk_events`, `user_blocks`, `safety_incidents`,
`saved_places`, and `favorites`.

Do not create future tables before their Feature is approved and implemented.

## Detailed Feature Requirements

Every phase must use the same completion template: purpose, user stories,
pages, navigation, business rules, GetX controllers, bindings, domain entities,
repository contracts, use cases, data sources, database tables, fields,
relationships, constraints, RLS rules, storage policies, realtime needs,
loading states, error states, empty states, offline behavior, retry behavior,
permissions, notifications, security rules, edge cases, acceptance criteria,
required tests, and Definition of Done.

### Phase 0: Foundation

Purpose: create the production app shell. User stories: launch app, validate
runtime configuration, hydrate theme and locale before the first frame, observe
connectivity, route through GetX, and show safe configuration errors. Pages:
configuration error and auth gate. Navigation: `GetMaterialApp`, `GetPage`,
route middleware, deep-link controller, and unknown-route handling. Business
rules: no Feature starts without explicit approval; no secrets are invented;
missing configuration blocks remote operations. Controllers: theme, locale,
network status, deep links, auth gate. Bindings: initial binding for long-lived
dependencies only. Domain: result and failure types, config value semantics,
auth state. Repositories: storage, secure storage, network info, auth contract.
Use cases: bootstrap, restore session, hydrate settings, observe connectivity.
Data sources: environment, shared preferences, secure storage, Supabase client,
connectivity plugin, app links. Tables: none beyond current Feature. RLS: every
future table starts with RLS enabled. Storage: local settings only; secure
storage for sensitive values only. Realtime: auth stream only. States: initial,
loading, ready, configuration error, offline. Errors: invalid config, storage
failure, connectivity failure. Empty: none. Offline: keep current view with
banner. Retry: manual. Permissions: none. Notifications: none. Security: no
token logs, no raw exceptions. Edge cases: corrupt storage, unsupported locale,
duplicate deep links. Acceptance: app starts without visual locale/theme flicker
where practical. Tests: bootstrap, bindings, routes, theme, locale, network,
deep links. Done: format, analyze, tests, coverage, CI.

### Phase 1: Authentication

Purpose: create and protect the unified account. User stories: sign up, verify
email, sign in, remember session, recover password, reset password, and log out.
Pages: login, sign up, verify email, forgot password, reset password, auth
complete, configuration error. Navigation: unauthenticated routes, verification
route, recovery route guarded by recovery middleware, verified route protected
from unverified users. Business rules: no account-type selection; confirm-email
sign-up may return user with no session; pending verification email survives
without storing a password; unverified login must not race back to login after a
sign-out event; recovery route needs active Supabase password-recovery state.
Controllers: auth gate, login, sign-up, verify email, forgot password, reset
password. Bindings: one per page. Domain entities: auth user, profile, session
state, pending verification state, password recovery state. Repositories:
auth repository. Use cases: sign up, sign in, restore session, resend, check
verification, send recovery, reset password, sign out. Data sources: Supabase
Auth, profiles table, local flags. Tables: profiles. Fields: id, full name,
preferred locale, theme mode, account status, execution eligibility status,
timestamps. Relationships: profile id references auth user id. Constraints: no
role or account-type fields; safe status enums. RLS: user reads own profile and
updates only safe fields. Storage: pending email and recovery flag only, no
passwords. Realtime: auth state stream. States: loading, validation error,
offline, rate limited, invalid session, unverified, verified, recovery. Errors:
invalid credentials, invalid link, expired link, server failure. Empty: none.
Offline: validate locally and block remote calls. Retry: resend/check/reset.
Permissions: none. Notifications: email links. Security: generic recovery
response, no account enumeration. Edge cases: null sign-up session, duplicate
link, used recovery link, app restart. Tests: unit, controller, route,
middleware, widget, storage, RLS SQL review. Done: protected routes and CI pass.

### Phase 2: Splash and Onboarding

Purpose: explain Spotter before home or mission features. User stories: first
launch user sees what Spotter does, unified account behavior, privacy, safety,
location use, notification use, and allowed task examples. Pages: splash,
onboarding steps, privacy step, safety step, final continue. Navigation:
first-launch gate after auth, skip for completed onboarding. Business rules:
ask no permission before need; no KYC or home logic. Controllers: splash and
onboarding controllers. Bindings: splash and onboarding bindings. Domain:
onboarding step and completion state. Repositories: onboarding preference.
Use cases: read completion, complete onboarding. Data sources: local storage.
Tables: none. RLS: none. Storage: onboarding completion flag. Realtime: none.
Loading: splash initialization. Errors: storage failure. Empty: no steps is a
build error. Offline: fully available. Retry: reload local state. Permissions:
education only. Notifications: none. Security: no background tracking.
Acceptance: first-time flow completes and stops before home. Tests: first
launch, returning user, RTL, dark, text scaling. Done: explicit approval needed
for next phase.

### Phase 3: Unified Profile Foundation

Purpose: manage non-sensitive profile data for the one account. User stories:
edit full name, photo, contact preferences, language, saved locations, devices,
sessions, security settings, and account deletion request. Pages: profile,
edit profile, saved locations, devices, security, deletion request. Navigation:
verified and onboarded users only. Business rules: no KYC documents in profile;
execution eligibility displayed read-only. Controllers: profile, edit profile,
saved locations, devices, security. Bindings per page. Domain: profile, private
data, device session, saved place, profile completion. Repositories: profile,
settings, saved places, devices. Use cases: load, update safe fields, upload
photo, revoke session, request deletion. Data sources: Supabase tables and
storage. Tables: profiles, user_private_data, user_settings, user_devices,
saved_places. Relationships: all owned by user id. Constraints: safe fields
only from client. RLS: owner-only access. Storage: profile photo policy with
signed URLs if private. Realtime: session invalidation. Loading/errors/empty:
skeleton, upload errors, no saved places. Offline: cached safe display; queued
preferences only when safe. Retry: uploads and reads. Permissions: photo access
only when chosen. Notifications: security events. Tests: RLS, updates, upload,
session revoke. Done: profile complete without mission logic.

### Phase 4: KYC and Identity Verification

Purpose: verify identity and establish execution eligibility. User stories:
camera-only ID front capture, ID back capture, OCR, user review, data matching,
face capture, liveness, face match, manual review, resubmission, expiration,
and re-verification. Pages: KYC start, ID front, ID back, OCR review, face
capture, liveness, status, resubmission, expiry. Navigation: verified account
only; completion updates execution eligibility. Business rules: KYC status is
not an account type; user cannot approve themselves; sensitive data isolated.
Controllers: KYC, document capture, OCR review, face capture, status. Bindings:
per step. Domain: verification, document, OCR result, face match, liveness,
eligibility decision. Repositories: KYC, document storage, eligibility. Use
cases: start, capture, upload, run OCR, review, submit, poll status, resubmit,
expire. Data sources: Supabase, private buckets, OCR/liveness abstractions.
Tables: identity_verifications, identity_documents, execution_eligibility,
risk_events. Fields: status, document type, extracted data, expiry, review
reason, timestamps. RLS: owner can see own status; documents private; approval
only server-side. Storage: private buckets, signed URLs, retention policy.
Realtime: status updates. States: uploading, processing, review, rejected,
verified, expired. Errors: blurry image, OCR mismatch, liveness fail. Empty:
not started. Offline: capture only if encrypted local policy exists; upload
needs network. Retry: upload/OCR with limits. Permissions: camera at capture.
Notifications: approval, rejection, expiry. Security: redact logs; no national
ID in profile. Tests: OCR mapping, storage policy, RLS, state transitions.
Done: mission execution remains blocked until eligibility passes.

Implementation status: the secure provider-neutral orchestration foundation is
implemented for Egyptian national ID only. The app supports protected identity
routes, profile entry points, consent capture, camera-only front/back capture,
private Storage upload metadata, server-side state transitions, realtime status
observation, execution eligibility rows, RLS, Edge Function boundaries,
provider abstractions, and CI jobs for Edge Function checks.

Provider status: no approved production OCR, liveness, or face-match provider
is configured. The production path must return provider unavailable and must not
fake OCR, liveness, face match, manual approval, or final verification. Final
eligibility changes require trusted server-side decisions only.

### Phase 5: Unified Home

Purpose: one adaptive home for all users. User stories: see request action,
work action when eligible, KYC state, availability state, active missions,
offers needing response, review tasks, nearby opportunities, earnings, balance,
scheduled missions, alerts. Pages: home and alert summary. Navigation: after
onboarding. Business rules: no separate home per account type. Controllers:
home and alerts. Domain: home snapshot, alert, mission summary, wallet summary.
Repositories: home composition repository. Use cases: load, refresh, dismiss
alert. Data sources: Supabase views/RPCs and realtime. Tables: uses mission,
wallet, notification tables when available. RLS: only visible summaries.
Realtime: active missions, offers, alerts. States: loading, partial error,
empty sections. Offline: show cached safe summaries. Retry: section refresh.
Permissions: none. Notifications: alert inbox. Security: no exact performer
location before assignment. Tests: unified display, no type branching. Done:
home does not create missions by itself.

### Phase 6: Availability

Purpose: declare when and where eligible users can perform tasks. User stories:
available now, scheduled availability, recurring availability, work areas,
maximum distance, transportation, accepted mission types, minimum price,
equipment, languages, privacy, stop availability, expiration, conflict checks.
Pages: availability dashboard, schedule editor, work areas, preferences.
Controllers: availability, schedules, work areas. Domain: session, schedule,
work area, capability, conflict. Repositories: availability. Use cases: start,
stop, schedule, update preferences, detect conflicts. Data sources: Supabase
and location provider. Tables: availability_sessions, availability_schedules,
work_areas. RLS: owner writes; matching reads approximate availability only.
Realtime: availability changes. Loading: status changes. Errors: KYC missing,
location disabled, conflicts. Empty: no work areas. Offline: stop can be queued
safely; start requires network. Retry: sync. Permissions: location when needed.
Notifications: expiration reminders. Security: no idle exact location exposure.
Tests: eligibility, RLS, conflict, permission denial. Done: matching can rely
on availability.

### Phase 7: Maps and Places

Purpose: select and save places safely. User stories: search places, use map,
pin adjustment, entrance details, landmark, saved places, recent searches,
heatmap, GPS disabled handling. Pages: map picker, search, saved places,
details. Controllers: map picker, search, saved places. Domain: place,
coordinates, address, saved place. Repositories: places and geocoding. Use
cases: search, select, save, remove, use current location. Data sources: map
SDK abstraction, Supabase saved places, local recent searches. Tables:
saved_places and optional recent searches. RLS: owner-only saved places.
Realtime: none initially. States: map loading, search loading. Errors: GPS off,
geocode failure. Empty: no results or saved places. Offline: saved places and
safe cache. Retry: search/geocode. Permissions: location on demand. Security:
exact performer location hidden pre-assignment. Tests: permissions, pin adjust,
offline, RTL. Done: no location leak.

### Phase 8: Mission Creation

Purpose: create field tasks. User stories: select mission type, location,
details, questions, checklist, evidence requirements, attachments, date/time,
budget, matching method, cancellation policy, review, publish, save draft.
Pages: type, location, details, checklist, evidence, budget, schedule, review.
Controllers: mission draft, location, budget, review. Domain: mission draft,
mission type, checklist item, evidence requirement, attachment, budget.
Repositories: mission draft and publish. Use cases: create draft, validate,
save, publish, attach. Data sources: Supabase and private storage. Tables:
missions, mission_checklists, mission_checklist_items,
mission_evidence_requirements, mission_attachments. RLS: creator edits draft;
published visibility restricted to candidates. Storage: scoped attachments.
Realtime: publish event. States: draft saving, publishing. Errors: unsafe
request, invalid budget, unsupported item. Empty: no checklist. Offline: local
draft only; publish online. Retry: uploads/publish with idempotency.
Permissions: media only when attaching. Notifications: publish/offers.
Security: block illegal or dangerous tasks. Tests: validation, RLS, draft
restore, publish. Done: no payment capture unless payment scope is ready.

### Phase 9: Matching and Offers

Purpose: connect missions with suitable eligible performers. User stories:
candidate sees opportunity, sends offer, one counteroffer allowed, creator
compares ETA/price/trust and accepts one. Pages: opportunities, offer details,
offer form, compare offers. Controllers: opportunities, offer, comparison.
Domain: match candidate, offer, counteroffer, suitability. Repositories:
matching and offers. Use cases: load opportunities, send, expire, accept,
reject. Tables: mission_offers, mission_participants, mission_status_events.
RLS: candidate sees eligible missions only; creator sees offers for own
mission. Realtime: offers and acceptance. Errors: conflict, expired offer,
eligibility lost. Empty: no offers/opportunities. Offline: read only. Retry:
non-financial idempotent actions. Notifications: new, accepted, expired.
Security: no exact address until allowed. Tests: conflict, expiry, RLS,
realtime. Done: only one executor assigned.

### Phase 10: Payments and Wallet

Purpose: secure funds and immutable accounting. User stories: wallet balance,
available/pending/held/refund balances, mission payment, product amount,
service amount, platform fee, escrow, refund, partial refund, withdrawal,
transaction history. Pages: wallet, payment, transaction history, withdrawal,
refund status. Controllers: wallet, payment, withdrawal. Domain: wallet,
ledger entry, payment intent, escrow hold, refund, withdrawal, fee. Repositories:
wallet, payment provider, ledger. Use cases: create payment intent, confirm,
hold escrow, release, refund, partial refund, withdraw, reconcile. Data
sources: backend payment API, Supabase ledger, webhook receiver. Tables:
wallets, wallet_ledger_entries, payment_intents, escrow_holds, refunds,
withdrawals. RLS: user reads own wallet; Flutter cannot mutate balances or
ledger. Realtime: wallet and payment status. Errors: failed payment, expired
intent, chargeback, insufficient funds. Offline: no financial mutation. Retry:
idempotent backend requests only. Notifications: payment, refund, withdrawal.
Security: verified webhooks, idempotency, reconciliation, no direct balance
mutation from Flutter. Tests: ledger immutability, webhook mapping, RLS,
idempotency. Done: reconciliation and failure states complete.

### Phase 11: Mission State Machine

States: draft, published, matching, receiving_offers, assigned, accepted,
heading, arrived, checked_in, working, waiting_for_client,
evidence_submitted, revision_requested, completed, auto_completed, cancelled,
failed, disputed, archived.

Every transition must record actor, preconditions, validation, event log,
timestamp, notification, financial effect, cancellation effect, and failure
handling. Creator can draft, publish, accept offers, request revision, cancel
within policy, complete, dispute, archive. Executor can accept assignment,
head to location, mark arrived, check in, work, submit evidence, respond to
revision, fail with reason, request safety exit. System can match, expire
offers, auto-complete, fail stale missions, freeze funds, archive. Preconditions
include ownership, executor assignment, eligibility, payment hold, geofence,
required evidence, cancellation policy, and no conflicting active mission.
Validation is server authoritative. Financial effects include escrow hold,
release, refund, partial refund, fee capture, frozen funds, or no-op. Failure
handling creates status events and notifications. Tests: full transition table,
invalid actor, invalid precondition, idempotency, event log, RLS. Done: no UI
can bypass the state machine.

### Phase 12: Live Tracking

Purpose: track active executor location only when justified. User stories:
start exact tracking after heading, show ETA, route, last timestamp, weak GPS,
offline queue, stop on completion. Pages: tracking map inside mission room.
Controllers: tracking and ETA. Domain: location point, route, geofence, queue
item. Repositories: tracking. Use cases: start, enqueue, upload, subscribe,
stop. Tables: mission_location_points. RLS: creator and executor see active
mission tracking only; no historical access after retention period. Storage:
offline queue encrypted if needed. Realtime: location points. Errors: weak GPS,
permission denied, upload failure. Offline: queue with battery-aware intervals.
Retry: background sync. Permissions: background location only when mission is
active. Notifications: tracking started/stopped. Security: approximate location
before assignment, exact only during allowed mission period. Tests: permission,
queue, RLS, stop conditions. Done: tracking cannot run outside active mission.

### Phase 13: Check-In

Purpose: prove arrival. User stories: geofence check-in, time-in-area,
entrance photo, camera metadata, optional OTP, optional QR, client confirmation,
weak GPS alternative. Pages: check-in flow and failure recovery. Controllers:
check-in, geofence, OTP/QR. Domain: check-in, geofence result, proof. Tables:
mission_checkins. RLS: mission participants only. Storage: entrance photo
private. Realtime: check-in event. Errors: outside geofence, weak GPS, bad OTP,
camera denied. Offline: capture proof and sync if policy allows. Retry: GPS
refresh and upload. Permissions: location/camera at check-in. Notifications:
arrival/check-in. Tests: geofence, alternatives, metadata, RLS. Done: state
machine moves only with valid check-in.

### Phase 14: Mission Room

Purpose: central workspace for an assigned mission. User stories: view state,
map, chat, checklist, evidence, timeline, attachments, receipts, budget, system
messages, change request, revision request, support, dispute. Pages: mission
room tabs and detail panels. Controllers: mission room, timeline, checklist.
Domain: mission room snapshot, timeline event, participant capability. Tables:
uses mission, messages, evidence, status events. RLS: participants only.
Realtime: state, checklist, chat, evidence. Errors: stale state, permission
loss. Empty: no messages/evidence yet. Offline: cached read and queued safe
messages/evidence. Retry: sync queue. Permissions: camera/location per action.
Notifications: state and messages. Security: hide disallowed contact info.
Tests: participant access, realtime, queued actions. Done: room reflects state
machine truth.

### Phase 15: Chat

Purpose: mission-specific communication. User stories: send text, images,
files, voice notes, see statuses, report, archive read-only after close. Pages:
chat room and attachment preview. Controllers: chat and attachment upload.
Domain: message, attachment, delivery status. Tables: mission_messages,
mission_attachments. RLS: participants only; archived mission read-only.
Storage: private attachments. Realtime: messages and read state. Errors:
upload failed, blocked content, closed mission. Empty: no messages. Offline:
outbox queue. Retry: upload/send idempotently. Permissions: microphone/media
on demand. Notifications: new message with sensitive redaction. Security:
block off-platform contact attempts before assignment when required. Tests:
RLS, queue, archive, redaction. Done: no messages leak outside mission.

### Phase 16: Evidence

Purpose: collect proof of completed work. User stories: capture image, video,
receipt, document, text answer, timestamp, location, quality check, required
and optional evidence, retake, upload progress, versioning. Pages: evidence
capture, review, upload, submitted evidence. Controllers: evidence capture and
upload. Domain: evidence requirement, evidence item, metadata, version. Tables:
mission_evidence_requirements, mission_evidence. Storage: private bucket.
RLS: creator and executor access according to mission state. Realtime: upload
and submission. Errors: missing required item, poor quality, upload fail.
Offline: local encrypted upload queue if policy allows. Retry: resumable
upload. Permissions: camera/media/location per evidence type. Notifications:
submitted/revision requested. Security: signed URLs, retention, metadata
integrity. Tests: required validation, upload, RLS, versioning. Done: mission
cannot complete without required evidence.

### Phase 17: Notifications

Purpose: deliver timely events. User stories: in-app inbox, push, preferences,
read/unread, deep-link routing, redacted sensitive content, delivery status.
Pages: inbox and preferences. Controllers: notifications and preferences.
Domain: notification, preference, delivery status. Tables: notifications,
notification_preferences. RLS: owner-only. Realtime: in-app notifications.
Errors: token registration failure, denied permission. Empty: no notifications.
Offline: cache inbox and sync read state. Retry: token registration. Permissions:
push notification permission on demand. Security: redact mission sensitive
content. Tests: preferences, RLS, deep links, redaction. Done: no notification
opens unauthorized data.

### Phase 18: Reviews and Trust

Purpose: assess behavior and quality. User stories: creator rates executor for
arrival, completion, evidence, checklist, communication, cancellation, dispute;
executor rates creator for clarity, response, payment behavior, scope changes,
respect. Pages: review form, trust summary. Controllers: review and trust.
Domain: review, trust metric, score input. Tables: reviews, trust_metrics.
RLS: participants create one review per completed mission; users read allowed
summaries. Realtime: trust update optional. Errors: duplicate review, invalid
mission state. Empty: no reviews. Offline: draft review locally. Retry: submit.
Security: trust score based on actual data, not stars only. Tests: one review,
RLS, score update. Done: trust metrics cannot be client-mutated directly.

### Phase 19: Unified Profile and Passport

Purpose: show a user passport across both requesting and performing contexts.
User stories: view profile, KYC status, execution eligibility, availability,
skills, equipment, transportation, languages, work areas, created missions,
executed missions, completion rate, on-time rate, cancellation rate, reviews,
trust, earnings, security, sessions. Pages: passport, stats, reviews, security.
Controllers: passport, stats, reviews. Domain: passport, metric, review
summary. Tables: aggregates from profile, missions, reviews, trust, wallet.
RLS: owner and allowed counterpart views only. Realtime: active metrics
optional. Errors: private data hidden, missing stats. Empty: no history.
Offline: cached own passport. Retry: refresh. Security: no KYC documents shown.
Tests: visibility matrix, metrics. Done: still one account model.

### Phase 20: Disputes

Purpose: resolve mission conflicts fairly. User stories: open case, select
reason, view timeline, GPS evidence, media, chat, checklist, receipts,
statements, frozen amount, resolution, full refund, partial refund, full
payment, partial payment, appeal, case history. Pages: open dispute, evidence
review, case timeline, decision, appeal. Controllers: dispute and evidence
review. Domain: dispute, statement, decision, frozen funds, appeal. Tables:
disputes, dispute_evidence, mission_status_events. RLS: participants and
authorized review processes only. Storage: private dispute evidence. Realtime:
case updates. Errors: late dispute, missing evidence. Empty: no cases. Offline:
draft statement only. Retry: uploads. Notifications: opened, response needed,
decision, appeal. Security: freeze funds server-side; no client decision.
Tests: RLS, frozen funds, decisions, appeals. Done: financial effects are
audited.

### Phase 21: Safety

Purpose: protect users during missions. User stories: SOS, emergency contact,
unsafe location report, leave mission for safety, safety check-ins, night
mission rules, dangerous address blocking, report user, report mission, hide
exact address before assignment, safety event log. Pages: safety center, SOS,
report, safety check-in. Controllers: safety and reports. Domain: safety
incident, emergency contact, unsafe exit. Tables: safety_incidents,
support_tickets, risk_events. RLS: user owns incidents; mission participants
see allowed safety status. Realtime: active safety alerts. Errors: SOS send
failure. Offline: local emergency action guidance and queued report. Retry:
report sync. Permissions: phone/location only when needed. Notifications:
safety alerts. Security: minimize sensitive exposure. Tests: unsafe exit,
dangerous address block, RLS. Done: safety action can end active work safely.

### Phase 22: Fraud and Risk

Purpose: detect and limit abuse. User stories: system detects fake GPS,
impossible movement, old or internet images, reused evidence, duplicate
accounts, shared devices, suspicious payments, unusual withdrawals, repeated
missions between same users, off-platform contact, risk score, limits,
re-verification, temporary restriction. Pages: user-facing restriction notice
and resubmission path. Controllers: risk notice. Domain: risk event, risk
score, restriction. Tables: risk_events, user_blocks. RLS: users see only
their own restriction status, not full detection internals. Realtime:
restriction updates. Errors: false positive appeal. Offline: restrictions
cached. Notifications: restriction, re-verification. Security: detection rules
server-side. Tests: risk event creation, restriction gate. Done: no sensitive
risk logic exposed in Flutter.

### Phase 23: Scheduled Missions

Purpose: support future and recurring tasks. User stories: future date, time
window, recurring mission, reminders, executor availability, rescheduling,
conflict detection, cancellation policy. Pages: schedule editor, recurring
rules, reminders. Controllers: schedule and recurrence. Domain: schedule,
recurrence, conflict. Tables: missions with schedule fields and optional
mission_schedules. RLS: creator and assigned executor. Realtime: schedule
changes. Errors: conflict, invalid time, expired window. Empty: no scheduled
missions. Offline: draft only. Retry: schedule save. Notifications: reminders
and changes. Security: timezone correctness. Tests: recurrence, conflict,
cancellation. Done: state machine handles scheduled states.

### Phase 24: Route Missions

Purpose: match missions near a user's route. User stories: define route, see
missions near route, detour threshold, time conflict checks, multi-mission
sequencing, approval, route privacy. Pages: route planner, route opportunities,
sequence review. Controllers: route planner and sequencing. Domain: route,
detour, sequence, route opportunity. Tables: route_mission_preferences
optional, mission route matches. RLS: route private to owner; candidates see
only allowed matches. Realtime: route opportunity updates optional. Errors:
route unavailable, conflict. Empty: no route matches. Offline: saved route
draft. Retry: route matching. Permissions: location when planning. Security:
route privacy and retention. Tests: detour, conflicts, privacy. Done: no route
leak.

### Phase 25: Business Workspaces Future Scope

Purpose: allow a user to link to a separate business workspace later without
changing the normal account model. User stories: organizations, branches, team
members, permissions, audit templates, bulk missions, reports, invoices, API,
webhooks. Pages: workspace switcher, branch management, templates, reports.
Controllers: workspace, branch, template, report. Domain: workspace, branch,
membership, permission, template. Tables: organizations, organization_members,
branches, audit_templates, invoices, webhook_endpoints. RLS: membership-based
access; normal user account remains unified. Realtime: bulk mission status.
Errors: permission denied, branch inactive. Offline: read cached templates.
Security: API keys and webhooks server-side only. Tests: membership matrix,
template RLS, bulk creation. Done: no business scope before explicit approval.

### Phase 26: Home Care Future Scope

Purpose: future sensitive care services after legal, insurance, privacy, and
professional verification prerequisites. Distinctions: nurse provides licensed
medical care; non-medical caregiver helps with daily living under non-clinical
limits; companion provides social presence and simple assistance. User stories:
professional verification, care recipient profile, home-care booking, visit
records, vital signs where legally allowed, medication reminders within policy,
emergency workflow, caregiver notes, family visibility, medical dispute
escalation. Pages: care eligibility, provider verification, care booking,
visit room, visit record, emergency, privacy consent. Controllers: care
booking, provider verification, visit record, emergency. Domain: care provider,
credential, care recipient, care plan, visit record, vital sign, medication
rule, emergency event. Tables: care_credentials, care_recipients, care_plans,
care_visits, care_visit_records, care_vitals, care_emergency_events. RLS:
strict care-team access; private medical-like data separated from normal
profile; signed URLs only. Storage: private documents and visit media.
Realtime: active visit safety and emergency events. Errors: credential expired,
medical restriction, emergency escalation. Offline: emergency guidance and
encrypted visit draft if legally allowed. Retry: record sync. Permissions:
camera, location, notifications only in visit context. Notifications: visit
start/end, emergency, medication reminder if approved. Security: staged rollout,
professional verification, medical privacy, legal and insurance review before
launch. Tests: credential gates, privacy access, emergency flow. Done: cannot
ship until external legal, insurance, and compliance requirements are satisfied.
