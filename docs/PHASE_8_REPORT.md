# Phase 8 release preparation report

## Status

Implemented release preparation for Outflow 1.0.0+1. This is **not production
acceptance**: owner signing, completed native sign-in, authenticated live SQL/RLS
and Edge Function verification remain outstanding. No Phase 9 work is authorized.

## Implemented changes

- Removed the OUTFLOW_DEMO environment switch and bootstrap bypass. VS Code now
  launches authenticated cloud mode using config/local.json. Preview constructors
  and in-memory repositories remain injectable automated-test fixtures; they are
  not selectable through the normal app entry point. Real accounts start empty.
- Applied owner-approved namespace/application ID com.dhanush.outflow and moved
  MainActivity to its matching Kotlin package. Existing toolchain versions remain.
- Added provisional forest/white/green vector launcher branding, adaptive icon,
  pre-Android-12 static splash, and Android 12+ native splash configuration.
- Release signing uses private android/key.properties and an external keystore.
  Missing credentials fail the release task; no debug-key fallback or generated
  release passwords. Added a placeholder-only properties example.
- Indexed immutable ledger daily totals/counts: one construction pass replaces
  repeated full scans for heatmap day queries. History grouping uses one pass and
  transaction rows render lazily. Shared screen width/spacing and tab state remain.
- Guarded duplicate expense-deletion confirmation dialogs and provided Home
  navigation after deleting an expense opened without a previous route.
- Set system icon brightness from the active light/dark theme.
- Removed unused biometric/fingerprint permissions merged by secure-storage
  dependencies. Session storage uses the default non-biometric encrypted path.
- Documented setup, signing, fingerprints, builds, installation and release gates.
  Existing pubspec version already equals 1.0.0+1. No dependencies added or removed.

## Validation evidence

- flutter pub get: passed (Android-only process setting FLUTTER_WINDOWS=false on
  this Windows host without symlink support).
- dart format lib test: passed.
- flutter analyze: passed, no issues found (final run).
- flutter test: 85 tests passed in the final complete suite. Includes authentication routing/lifecycle, account isolation,
  cloud stale-response ordering, expense CRUD/forms/errors, exact paise/date and
  analytics rules, zero markers, heatmap, theme/layout, preferences, CSV protection,
  profile/deletion failures, navigation, and new large-ledger/lazy-list regressions.
- New tests verify 1,000 maximum-value expenses total exactly 999999999000 paise,
  leap-day grouping, immutable collections, distinct zero/unrecorded/future states,
  disabled environment preview and lazy rendering/scrolling of 1,000 rows.
- Existing History interaction test now pumps viewport layout after ensureVisible
  before tapping a nested heatmap cell; assertions and behavior are retained.
- Debug Android build succeeded using config/local.json and installed NDK
  28.2.13676358 (r28c). APK exists at build/app/outputs/flutter-apk/app-debug.apk.
  This is a debug-signed development artifact, not a signed production release.
- Earlier Phase 8 debug artifact installed and launched on emulator-5554. Visually verified sign-in screen,
  Outflow icon and native Google account chooser. The emulator has no Google
  account, so token exchange, authenticated CRUD/session restore and account
  switching could not be tested live. No credentials were entered or invented.
  Updating the final debug artifact failed with Android internal-storage error:
  "Requested internal only, but not enough space". Emulator data was not deleted.
  Final-source installation/runtime acceptance remains outstanding.
- Release build attempted with existing public local configuration. Failed safely:
  task :app:validateOutflowSigning: 'Release signing is missing. Configure
  android/key.properties; see docs/RELEASE_GUIDE.md.' No release APK generated.

- Node-executed pure account-deletion policy test passed: matching caller, Google
  provider, recent OAuth AMR; mismatched/expired/future/refresh-only claims rejected.
  This is not a Deno deployment or Edge integration test.

## Security review and live checks

Reviewed both existing migrations without rewriting them: owner RLS USING/WITH
CHECK, immutable ownership/IDs/creation timestamps, caller-scoped RPCs, restricted
anon/public grants, private serialization lock, transactional expense/zero-day
invariants, and cascade deletion. Reviewed per-account Riverpod disposal, secure
SDK session persistence, caller ownership checks before/after asynchronous RPCs,
server-only account deletion and recent OAuth AMR checks, CSV escaping/formula
protection, and Android permissions/backup settings.

Read-only checks against the configured Supabase project confirmed:

| Check | Result |
| --- | --- |
| Public configuration fields | Exactly URL, publishable key, Google Web client ID |
| Publishable key prefix | Valid public key type |
| Auth settings endpoint | HTTP 200; Google enabled |
| Anonymous expenses read | HTTP 401 |
| Anonymous zero-spending records read | HTTP 401 |
| Anonymous profiles read | HTTP 401 |

These results establish anonymous denial only. They do not establish authenticated
cross-account isolation, database trigger behavior, transactional concurrency,
recent-auth claims, or deployed account deletion. Run supabase/tests SQL scripts
against a disposable backend and exercise two real test accounts. No administrative
credentials were requested or placed in Flutter. Public config remains ignored;
secure session tokens and financial rows are not logged by application code.
Verbose Gradle logs can include encoded public build defines; local build logs
remain under ignored build/. There is no Git repository metadata available in this
workspace, so a Git history/diff audit could not be performed.

## Remaining owner actions and limitations

1. Update Google Android OAuth clients to com.dhanush.outflow for the debug and
   final release SHA-1 certificates. Creating the account chooser is not proof
   that the registered Android client or token exchange is correct.
2. Supply a private release keystore and ignored android/key.properties. Ignored
   config/production.json is prepared from the three existing public client values;
   confirm that it targets the intended Supabase project before distribution.
3. Execute live SQL security/data-management/concurrency acceptance and deploy/
   verify delete-account. Confirm recent OAuth AMR claims work with native login;
   fail-closed account deletion is intentional if deployment or claims are absent.
4. Complete physical-device journeys with test accounts, including restart,
   midnight/date rollover, offline/slow requests, CSV saving, sign-out/switch,
   cloud restoration, and destructive flows. Automated mocks cover application
   behavior but cannot establish actual network/device/backend behavior.
5. Build, verify certificate/package, install and accept the signed release APK
   using RELEASE_GUIDE.md. No release APK location can be claimed yet.

Flutter warns flutter_file_dialog applies Kotlin Gradle Plugin and will need
built-in Kotlin migration for a future Flutter release; current debug compilation
succeeds. No Gradle/AGP/Kotlin/Java/NDK version changes were made. No NDK downloads
or environment repairs were attempted. No persistent offline expense storage,
write queue, or background transaction detection was introduced. Provisional
branding still needs owner approval; iOS native acceptance remains future scope.

## Files created

- CHANGELOG.md; docs/RELEASE_GUIDE.md; docs/PHASE_8_REPORT.md.
- android/key.properties.example; ignored config/production.json (public fields only).
- android/app/src/main/kotlin/com/dhanush/outflow/MainActivity.kt (moved package).
- Android res/drawable/outflow_mark.xml, res/values/colors.xml,
  res/mipmap-anydpi/ic_launcher.xml, res/mipmap-anydpi-v26/ic_launcher.xml,
  res/values-v31/styles.xml, res/values-night-v31/styles.xml.
- test/release_foundation_test.dart.

## Files modified

- lib/core/config/app_config.dart; lib/app/bootstrap.dart; lib/app/app.dart.
- lib/features/expenses/domain/expense_ledger.dart;
  lib/features/expenses/presentation/expense_details_screen.dart.
- lib/features/history/domain/history_query.dart;
  lib/features/history/presentation/history_screen.dart;
  lib/core/widgets/foundation_components.dart.
- android/app/build.gradle.kts; android/app/src/main/AndroidManifest.xml;
  Android drawable and drawable-v21 launch backgrounds;
  .vscode/launch.json; test/history_widget_test.dart.
- README.md; AGENTS.md; docs/PROJECT_SPEC.md; docs/DESIGN_SYSTEM.md;
  docs/BACKEND_SETUP.md; docs/PRIVACY.md; docs/PHASE_7_SETUP.md.

Existing owner configuration values and deployed migrations were not modified.
An ignored config/production.json was added with only the same three public values.

## Final debug artifact inspection

Native SDK aapt2 confirmed package com.dhanush.outflow, versionName 1.0.0,
versionCode 1 and label Outflow. Final merged permissions are Internet plus the
app-specific non-exported-receiver signature permission; biometric/fingerprint,
SMS and broad storage permissions are absent.

- File: build/app/outputs/flutter-apk/app-debug.apk
- Size: 175792213 bytes (universal unoptimized development APK).
- SHA-256: F3CB7C8F85F953B41214C47CA55CDBA37E6F52A564FE2856A2D71EE86188E428
- Final debug compilation: succeeded after the manifest permission cleanup.
- Signed release APK: absent; private owner release signing still required.

The SDK apkanalyzer batch script rejected this host's Java 25 version string;
manifest inspection used the installed native aapt2 tool successfully. No Java
settings were changed. Final artifact runtime installation remains blocked by
emulator storage, as described above.

## Subsequent owner-requested storage cleanup

The historical debug APK and build/.dart_tool/android/.gradle folders were removed
to reclaim space. The artifact path above is historical and no longer exists.
See STORAGE_CLEANUP.md for the before/after space measurements, shared-cache
cleanup, preserved emulator account data and compact release build script.
