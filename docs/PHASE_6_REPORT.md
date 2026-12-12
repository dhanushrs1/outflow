# Phase 6 implementation report

Phase 6 code is implemented and local validation passes. External dashboards,
live PostgreSQL/RLS/concurrency checks, and native Google/device acceptance are
still pending. Phase 7 has not started.

## Implemented

- Compile-time Supabase configuration with safe startup errors and ignored local
  configuration. Only explicit non-release previews use seeded sample records.
- Native Google ID-token sign-in through Supabase, restoration splash, cancellation
  and error handling, refresh events, sign-out, and account switching.
- Secure SDK session/PKCE persistence, serialized session storage operations, and
  explicit persisted-session removal at sign-out. No local financial database.
- Protected GoRouter destinations. Independent Riverpod containers and routers
  discard previous account state, drafts, filters, chart state, and navigation.
  Repositories reject mismatched owners and late responses after identity changes.
- Cloud expense CRUD, explicit zero-day operations, and profile initialization.
  All financial screens consume the same returned ledger snapshot. Pull refresh,
  foreground refresh, and confirmed writes keep those screens synchronized.
- Stable form UUIDs prevent duplicate rows after ambiguous failed responses.
  Failed drafts remain editable; no offline queue or unconfirmed success message.
- Actual authenticated display name, available HTTPS avatar with fallback, email
  from Auth, and profile switch/sign-out actions. Existing financial layouts remain.

## Database

Migration: `supabase/migrations/202612120001_outflow_cloud.sql`.

`profiles`, `expenses`, and `zero_spending_days` have owner foreign keys, cascade
deletion, constraints, indexes, timestamps, and separate owner SELECT/INSERT/
UPDATE/DELETE RLS policies. UPDATE policies use both USING and WITH CHECK.
Anonymous access and broad inherited table grants are revoked; authenticated
roles receive CRUD only. Ownership, IDs, and creation timestamps cannot change.

Financial triggers serialize writes using private per-owner revision rows.
Expense insertion/movement removes conflicting zero markers atomically; zero
marking rejects existing expenses. Caller-role RPCs preserve RLS and return one
consistent snapshot. Internal definer helpers have fixed search paths, explicit
identity checks, and restricted execution. These database guarantees require the
prepared live acceptance tests before deployment; they are not established by mocks.

## Files created

- `config/example.json`
- `lib/app/bootstrap.dart`
- `lib/core/config/app_config.dart`
- `lib/core/backend/cloud_api.dart`
- `lib/features/authentication/domain/auth_gateway.dart`
- `lib/features/authentication/data/supabase_auth_gateway.dart`
- `lib/features/authentication/data/secure_session_storage.dart`
- `lib/features/authentication/application/auth_providers.dart`
- `lib/features/authentication/presentation/sign_in_screen.dart`
- `lib/features/expenses/data/supabase_expense_repository.dart`
- `lib/features/profile/data/profile_repository.dart`
- `supabase/migrations/202612120001_outflow_cloud.sql`
- `supabase/tests/security.sql`
- `supabase/tests/concurrency_setup.sql`
- `supabase/tests/concurrency_expense.sql`
- `supabase/tests/concurrency_zero.sql`
- `supabase/tests/concurrency_assert_cleanup.sql`
- `supabase/tests/README.md`
- `test/auth_session_test.dart`
- `test/auth_widget_test.dart`
- `test/cloud_repository_test.dart`
- `test/cloud_sync_test.dart`
- `docs/BACKEND_SETUP.md`
- `docs/PHASE_6_REPORT.md`

## Existing files modified

- `.gitignore`, `pubspec.yaml`, `pubspec.lock`, `README.md`, `AGENTS.md`.
- `docs/PROJECT_SPEC.md`, `docs/DESIGN_SYSTEM.md`.
- `lib/main.dart`, `lib/app/app.dart`, `lib/app/router/app_router.dart`.
- `lib/core/widgets/foundation_components.dart` for reusable refresh behavior.
- `lib/features/expenses/domain/expense.dart` for optional retry request IDs.
- `lib/features/expenses/application/expense_providers.dart` for production cloud
  selection, refresh, write coordination, and stale-response protection.
- Expense entry/details screens for retry identity and cloud-appropriate messaging.
- Home screen/header/quick actions/state widgets for refresh, identity, and messaging.
- History screen/day-details sheet and Analytics screen for refresh and messaging.
- Profile screen for authenticated identity and account actions.
- Existing analytics/dashboard/expense-form/expense-workflow/history/navigation
  widget tests for explicit previews and updated copy/routing.
- `android/app/src/main/AndroidManifest.xml`: Internet permission and disabled
  backup of encrypted-session data. No Gradle/AGP/Kotlin/Java/NDK changes.
- Flutter regenerated plugin registration/dependency metadata for the added plugins,
  including desktop registrants; no hand-written desktop functionality was added.

## Dependencies added

| Package | Constraint | Purpose |
| --- | --- | --- |
| `supabase_flutter` | `^2.18.5` | Auth lifecycle and cloud RPC client |
| `google_sign_in` | `^7.2.0` | Native Google account selection and ID token |
| `flutter_secure_storage` | `^11.2.0` | Secure SDK session persistence |
| `uuid` | `^4.7.0` | Stable expense retry identity; now a direct dependency |

Existing Riverpod/GoRouter and Material UI dependencies were retained.

## Validation completed

- `flutter pub get`: passed.
- `dart format lib test`: completed.
- `flutter analyze`: no issues found.
- `flutter test --no-pub`: **65 tests passed**, including the full prior suite.

Tests cover session restoration and event ordering, protected routing, cancellation,
sign-out/switching, missing configuration, secure-storage contracts, stale account
responses, discarded drafts/filters, serialization, retry IDs, refresh ordering,
pull/foreground refresh, existing CRUD/zero-day rules, shared-screen synchronization,
and responsive light/dark UI. SDK cache access required execution outside the
workspace filesystem sandbox; no validation command repaired Android tooling.

No live SQL, RLS, concurrency, Google OAuth, session-restart-on-device, or Android
build tests were executed. No backend credentials were supplied; local Docker's
daemon was unavailable. Database scripts are prepared for a disposable test project.
The known Android NDK issue is unchanged and no Android build was attempted.

## Owner actions remaining

Follow [BACKEND_SETUP.md](BACKEND_SETUP.md): create a free Supabase project, apply
the migration, configure Google Auth Platform consent/test users, create Web and
Android OAuth clients, register the actual signing SHA-1 for `com.example.outflow`,
and enable/configure Supabase's Google provider. The Web OAuth secret belongs only
in Supabase's dashboard. No custom domain or Firebase setup is needed.

Supply `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, and `GOOGLE_WEB_CLIENT_ID` in
ignored `config/local.json`, then launch with
`flutter run --dart-define-from-file=config/local.json`. Run live database and
device acceptance before treating the integration as deployment-verified.

Recommended next step: complete that external setup and acceptance for Phase 6.
Any Phase 7 development requires new approval.
