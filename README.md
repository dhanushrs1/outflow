# Outflow

**Know where it goes.** A focused manual personal expense tracker for Android,
built with Flutter/Dart, Riverpod, GoRouter, and Supabase/PostgreSQL. Features include
manual expense CRUD, daily/weekly/monthly summaries, history, activity heatmap,
analytics, Google authentication, profile/preferences, CSV export, and account/data
management. INR is the only currency. Unrecorded days are never assumed zero.

## Setup and development

Follow [Backend setup](docs/BACKEND_SETUP.md). Fill the three public fields from
config/example.json in ignored config/local.json. Never overwrite your existing
configuration with the example. There is no .env loader and no demo login launch.

```powershell
flutter pub get
flutter run --dart-define-from-file=config/local.json
dart format lib test
flutter analyze
flutter test
```

On Windows without symlink support, enable Developer Mode or set the process-local
FLUTTER_WINDOWS=false for Android-only pub get. Dependencies are declared in
pubspec.yaml: Riverpod, GoRouter, Supabase, Google Sign-In, secure storage,
SharedPreferences (settings only), scoped file saving, version metadata, UUID,
and the installed SDK's material_ui. Manrope is bundled under SIL OFL.

## Architecture and security

lib/app composes routing and isolated account containers; lib/core owns themes,
shared UI/utilities, configuration and backend transport. Feature-first modules
separate presentation, domain calculations, and repositories. A single immutable
cloud ledger drives financial screens. Money uses integer paise; expense dates
are local calendar selections; metadata timestamps are UTC.

Supabase RLS and caller-scoped RPCs protect records. Sessions use secure storage;
only non-sensitive preferences use SharedPreferences. There is no permanent local
expense database or offline write queue. Normal startup always restores Supabase
authentication. Preview constructors remain only as injectable automated test
fixtures; command-line OUTFLOW_DEMO is no longer consumed.

Read [Project specification](docs/PROJECT_SPEC.md), [Design system](docs/DESIGN_SYSTEM.md),
[Privacy](docs/PRIVACY.md), and [Agent guide](AGENTS.md).

## Android release

Approved application ID: **com.dhanush.outflow**. Update Android OAuth clients to
this ID and the appropriate debug/release SHA-1. Version: **1.0.1+2**.
[Release guide](docs/RELEASE_GUIDE.md) covers keystore creation, public environment
configuration, APK builds, installation, acceptance and troubleshooting.
Release builds require a private owner-provided key; debug signing is never used
as the release fallback. NDK r28c 28.2.13676358 is installed; toolchain versions
are preserved. Branding is a provisional native vector arrow mark.

See [Phase 8 report](docs/PHASE_8_REPORT.md) for actual validation and remaining
gates. Database tests in supabase/tests require a disposable backend; mocks do
not establish live RLS, Edge Function behavior or native Google sign-in. This
preparation does not certify production readiness.

For compact ARM64 release builds and development disk maintenance, see
[storage cleanup](docs/STORAGE_CLEANUP.md) and the compact-build section in the
[release guide](docs/RELEASE_GUIDE.md). The earlier large debug APK was removed
in the owner-requested cleanup; no release APK exists until signing is configured.

## Published Android release and legacy code

Download the signed ARM64 APK from [Outflow v1.0.1](https://github.com/dhanushrs1/outflow/releases/tag/v1.0.1).
This is the Flutter Android application; the previous Next.js web application is
preserved on [archive/legacy-web-app-2026-12-13](https://github.com/dhanushrs1/outflow/tree/archive/legacy-web-app-2026-12-13).
The old web application is not part of the current main-branch file tree.

Release validation: 86 Flutter tests passed; Flutter analysis was clean; the signed
ARM64 release APK was built and its package/certificate verified. The owner reports
Google login working. Live database security/concurrency and account-deletion
acceptance are separate checks; this release does not certify them. A future UI
redesign based on owner-supplied references is not included in v1.0.1.
