# Google account selected, but Outflow stays on sign-in

## What was verified

The configured Supabase Google provider is enabled and new account creation is
allowed (disable_signup=false). Local and production public configuration match;
the Google Web client ID has the expected format. These checks do not establish
that the ID is correct or belongs to the same Google project as the Android client.

The release APK certificate was inspected without reading keystore passwords:

- Android package: com.dhanush.outflow
- Release SHA-1: 0A:97:22:C0:86:9D:00:93:6E:62:A7:20:0B:7A:74:40:85:EE:25:16

Google's Android sign-in library documents that configuration errors can return
`canceled` after account selection. That result was silently discarded by Outflow.
The app now displays a cancellation/incomplete-sign-in notice, identifies explicit
client configuration failures, and shows the notice in a floating snackbar so it
is visible even if the inline error text is below the current scroll position.
Normal cancellation still does not create a fake session or authenticate a user.

## Owner action: Google Cloud

1. Open Google Cloud Console and select the project containing the **Web client
   ID used by Outflow**. Use Google Auth Platform > Clients (or APIs & Services >
   Credentials in the older console layout).
2. Create or inspect an OAuth client of type **Android**.
3. Its package must be **com.dhanush.outflow**, not the old com.example.outflow.
4. Its SHA-1 must match the release fingerprint shown above. Keep a separate Android
   OAuth client for a debug key if you also use flutter run; debug/release keys differ.
5. Keep the **Web application client ID**, not the Android client ID, in
   GOOGLE_WEB_CLIENT_ID. Android and Web clients must use the intended Google project.
6. In Supabase Authentication > Sign In / Providers > Google, confirm that the
   allowed client IDs include this same Web client ID. OAuth client secrets belong
   only in the backend dashboard, never in Flutter JSON or chat.
7. If the Google consent screen is in Testing, add the Google account you are using
   as a test user. Allow configuration changes time to propagate, then retry.

Do not recreate the app, clear cloud records, weaken RLS, or add a fake login.
The same Google flow signs in an existing user or creates an allowed new Supabase
Auth user; no separate frontend registration database is needed.

## Verification after configuration

Install the refreshed signed APK, select a Google account, and confirm the app
opens Home. Confirm a new account starts empty and an existing account restores
its own cloud records. Restart and verify session restoration. Test another account
for isolation. If it still fails, report the visible message (without credentials).

Configuration registration, successful native token exchange, and authenticated
new/existing account acceptance remain unverified by the agent. Application tests
verify the visibility/retry behavior and existing routing; they do not prove Google
Cloud configuration or a live sign-in.

Reference: https://pub.dev/packages/google_sign_in_android#troubleshooting

## Patch validation

Version 1.0.1+2 includes the incomplete-sign-in message, explicit client configuration
error handling, and an on-screen snackbar. flutter pub get and dart format lib test
completed; flutter analyze reported no issues; all 86 Flutter tests passed. The
new widget regression checks cancellation feedback and retry access. Existing tests
continue to cover restored/expired sessions, routing and user-state isolation.
The Android release build result is recorded separately after completion.

Changed files: authentication/application/auth_providers.dart,
authentication/data/supabase_auth_gateway.dart,
authentication/presentation/sign_in_screen.dart, test/auth_session_test.dart,
test/auth_widget_test.dart, pubspec.yaml, CHANGELOG.md and release documentation.
No dependencies, platform toolchain versions, database schema or security policies
were changed. No password, OAuth token or account record was read or logged.

## Rebuilt signed APK

Release build succeeded: build/app/outputs/flutter-apk/app-arm64-v8a-release.apk,
approximately 18.3 MiB. Native manifest inspection confirmed versionName 1.0.1,
Android versionCode 2002 (build 2 plus Flutter's ARM64 split-ABI offset), and package
com.dhanush.outflow. apksigner verified the same release certificate SHA-1 shown
above. SHA-256 of this APK:
DE52DFCB7D72E288F293082483B7F7A7CED5E4B661D16D65CB45AA108456F9A0

No authorized Android device was connected, so installation and successful native
Google token exchange were not tested. The patch fixes silent failure reporting;
it cannot repair Google Cloud client registration from inside Flutter. Confirm the
package/fingerprint/Web-client registration before claiming login is fixed.

## Session and error handling update

The old message blamed Google provider client IDs for every Supabase Auth error.
It did not establish the cause. The sign-in screen now distinguishes audience,
nonce, disabled provider/signup, server/profile-trigger failures, and network
failures without displaying raw responses or tokens. Unknown failures include
only a sanitized HTTP status. Check Supabase Authentication logs at the attempt
time for the definitive backend reason; never share access or refresh tokens.

Session restoration no longer explicitly deletes saved credentials on refresh
failure. Retryable network failures retain the current identity and refresh token
while the SDK retries. Cloud access still requires Supabase authorization/RLS.
Terminal SDK sign-out events dispose the account state. Explicit sign-out still
removes secure credentials and clears Google account selection.

Supabase sessions normally persist using secure refresh tokens; short-lived access
JWTs refresh automatically. Do not extend JWT expiration to months. In Supabase
Auth session settings, check whether inactivity/time-box limits or single-session
policies have been enabled. Session revocation, account deletion, clearing app
data, uninstalling, or provider/security policy changes can require sign-in again.
An APK update with the same package and signing key should preserve app data.
Reference: https://supabase.com/docs/guides/auth/sessions

The latest screenshot proves Google selection reaches the Supabase exchange,
but does not identify the exact backend rejection. Live sign-in must be retested;
no Google/Supabase dashboard configuration has been changed automatically.
