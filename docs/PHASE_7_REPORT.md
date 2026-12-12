# Phase 7 implementation report

Phase 7 is implemented in the workspace. Google configuration is deferred as
requested. Phase 8 has not started.

## Development without Google

Choose **Outflow — development preview (no login)** in VS Code Run and Debug, or
run `flutter run --dart-define=OUTFLOW_DEMO=true`. No Google client ID is needed.
Preview remains an explicit non-release mode with in-memory sample records;
production login protection and RLS are preserved. Profile does not display a fake
Google identity or lifetime account totals. Cloud/account actions are disabled.
The existing `config/local.json` and applied Phase 6 migration were not edited.

## Profile and settings

- Account image with initials fallback, actual display name/email, provider, and
  creation date when available from Auth. Loading/missing-data/errors are explicit.
- Lifetime recorded expense count, integer-paise spending total, unique spending
  days, and explicit zero-day count, derived from the shared authenticated ledger.
- Immediate System/Light/Dark selection with device-wide persistence.
- Account-specific preferred payment, optional default category, and three positive,
  strictly increasing heatmap upper limits for four spending levels. Preview settings
  have their own namespace. INR remains the only currency.
- New untouched forms inherit defaults; dirty drafts and existing edited records
  retain their own values. History uses the saved intensity limits.
- Clean settings sections and reusable rows/dialogs, large-text/light/dark support,
  runtime package version, bundled Manrope/open-source licenses, and factual privacy.

## Exports and account management

CSV export fetches the caller's fresh cloud snapshot, checks ownership and active
identity, and opens Android's scoped document-saving picker. Separate files cover
expenses and confirmed zero dates. Expense CSV contains ID/date/decimal-INR amount/
category/payment/note/UTC creation/update timestamps. All fields are quoted and
escaped; UTF-8/BOM, CRLF rows, Unicode, and multiline values are preserved. Formula
prefixes, including hidden whitespace/control prefixes, are neutralized. There is
no broad storage permission or maintained export archive. The native plugin cleans
temporary source files on normal completion/cancel/error; interrupted process
cleanup remains an OS concern. User-selected copies remain under the user's control.

Delete all data requires `DELETE DATA` confirmation. The new database RPC derives
the owner from `auth.uid()`, locks that owner's revision row, deletes both financial
tables in one transaction, and returns the confirmed empty shared snapshot. It
does not delete Auth/profile or other users. Errors preserve existing app state.

Delete account requires `DELETE ACCOUNT`, the deployed Edge Function, and Google
OAuth authentication within five minutes. The function verifies the bearer token
through Auth.getUser before examining claims, requires matching subject/recent OAuth
AMR, and uses server-only administrative deletion against exactly that verified
user. Token refresh iat does not count as recent authentication. Database cascades
remove personal rows. Missing deployment, unsuitable authentication, or server
failure never simulate successful deletion. Confirmed deletion attempts local
account-preference removal and signs out. The Google account itself is untouched.

Sign-out and account switching have confirmation dialogs. Existing independent
account containers/router lifetimes discard financial state, drafts, and filters.
Account defaults are isolated by UUID; device appearance intentionally remains.

## Files created

- `.vscode/launch.json` — explicit preview and authenticated launch choices.
- `lib/features/profile/domain/preferences.dart`
- `lib/features/profile/domain/csv_export.dart`
- `lib/features/profile/domain/spending_overview.dart`
- `lib/features/profile/data/preference_store.dart`
- `lib/features/profile/data/export_service.dart`
- `lib/features/profile/data/account_repository.dart`
- `lib/features/profile/application/preference_providers.dart`
- `lib/features/profile/application/profile_providers.dart`
- `lib/features/profile/presentation/privacy_information.dart`
- `lib/features/profile/presentation/widgets/account_card.dart`
- `lib/features/profile/presentation/widgets/settings_row.dart`
- `lib/features/profile/presentation/widgets/settings_dialogs.dart`
- `supabase/migrations/202612120002_outflow_data_management.sql`
- `supabase/functions/delete-account/index.ts`
- `supabase/functions/delete-account/deletion_policy.ts`
- `supabase/functions/delete-account/deletion_policy_test.ts`
- `supabase/config.toml`
- `supabase/tests/data_management.sql`
- `test/preferences_test.dart`
- `test/csv_export_test.dart`
- `test/profile_widget_test.dart`
- `test/support/memory_preferences.dart`
- `docs/PRIVACY.md`
- `docs/PHASE_7_SETUP.md`
- `docs/PHASE_7_REPORT.md`

## Existing files modified

- `lib/main.dart` — Manrope license registration.
- `lib/app/app.dart` — root appearance state and isolated account dependencies.
- Authentication domain identity and Supabase gateway — real creation/provider metadata.
- Profile repository and screen — preserve identity metadata and implement settings UI.
- Expense repository interface, demo/cloud implementations, and controller — transactional
  clear-all support with existing write coordination and snapshot synchronization.
- Add Expense screen — defaults for new untouched forms.
- History threshold model and spending heatmap — validation and preference application.
- `pubspec.yaml`, `pubspec.lock` — dependencies and bundled font-license asset.
- Existing UI/auth/sync tests — inject an in-memory preference store and update the
  previous Profile-placeholder expectation; earlier behavioral coverage is retained.
- `AGENTS.md`, `README.md`, `docs/PROJECT_SPEC.md`, `docs/DESIGN_SYSTEM.md`.
- Flutter-generated plugin registration/dependency metadata, as required by pub get.

No Gradle, Kotlin, Java, NDK, or signing versions were changed. No Android build,
platform regeneration, Google dashboard change, or live deployment was attempted.

## Dependencies

| Package | Version constraint | Purpose |
| --- | --- | --- |
| `shared_preferences` | `^2.5.6` | Non-sensitive settings; promoted from transitive to direct |
| `package_info_plus` | `^10.2.2` | Runtime app version/build |
| `flutter_file_dialog` | `^3.3.6` | Scoped Android document saving |

The server function pins `@supabase/supabase-js` to `2.120.0`; it is not a Flutter
dependency. All administrative credentials come from the server environment.

## Validation

- `flutter pub get`: passed with process-local `FLUTTER_WINDOWS=false` to avoid
  this machine's unavailable Windows desktop symlink support. Android settings
  and Windows system configuration were unchanged.
- `dart format lib test`: completed; final pass changed no files.
- `flutter analyze`: no issues found after final style corrections.
- `flutter test --no-pub`: **82 tests passed**, covering existing features plus
  Profile/fallbacks, theme switching/persistence, defaults, account-specific settings,
  heatmap validation/application, CSV/Unicode/quoting/formula defense, export
  cancellation/identity changes, confirmations, deletion failure, sign-out/switching,
  cross-account isolation, and narrow large-text layouts in both themes.
- Pure Edge deletion-policy test executed successfully with Node TypeScript support
  and a Deno.test adapter: matching Google identity/recent OAuth succeeds; wrong
  identity/provider, stale/future authentication, refresh alone, and missing AMR fail.
- Edge entrypoint passed Node's TypeScript syntax check. This is not a Deno typecheck,
  deployed-handler integration test, or live account deletion test.

## External requirements and blockers

Google setup and real sign-in remain pending at the owner's request. The new
Phase 7 SQL migration and Edge Function must be deployed before their cloud
operations can succeed. Live two-user SQL/RLS/concurrent-delete acceptance, native
Android document saving/session behavior, and real account deletion remain unverified.
Database scripts are prepared; there is no configured test database or running
local PostgreSQL used by this agent. The known NDK issue remains outside scope.

Follow [PHASE_7_SETUP.md](PHASE_7_SETUP.md) when ready. It lists the short deployment
steps and acceptance checks. [PRIVACY.md](PRIVACY.md) documents actual data behavior.
The next action is review/acceptance of Phase 7; Phase 8 requires new approval.
