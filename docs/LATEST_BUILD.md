# Current build: 1.0.3+4

The sign-in page now uses a restrained brand header, clear headline, one Google
sign-in action, persistent-session explanation, and a working privacy destination.
It scrolls and supports narrow screens, large text and light/dark themes.

## Authentication fixes and limits

- Removed forced Google sign-out before every explicit sign-in attempt. Account
  switching and explicit sign-out still clear Google selection.
- An expired access token is not itself a sign-out event. Retryable refresh/network
  failures preserve the saved refresh token and current identity while the SDK retries.
- Genuine SDK sign-out events still clear all account-specific state. Supabase/RLS
  remains responsible for authorizing every cloud request; no offline financial
  database or fake session was introduced.
- Supabase errors now have predefined safe explanations for audience/nonce,
  disabled provider/signup, account restrictions, network and server failures.
  Raw error bodies, OAuth tokens, credentials and SQL details are never displayed.

The screenshot did not contain the actual Supabase error code. The cause of that
particular live exchange remains unverified. See GOOGLE_LOGIN_TROUBLESHOOTING.md
for dashboard checks. No backend configuration, migrations or security policies
were modified. No Android device was connected during implementation.

Install the updated signed APK over the existing release installation. Do not
uninstall or clear application data if you want to preserve the saved login.
The same package ID and release certificate are retained. Sessions can last for
months under default Supabase policy, but revocation, app-data removal, explicit
sign-out and backend security policies can require authentication again.

## Validation

flutter pub get and dart format lib test completed. flutter analyze reported no
issues; all 92 tests passed. Coverage includes temporary refresh interruptions,
safe error explanations, persisted session storage reopened under the same key,
account-state disposal, and large-text sign-in/privacy navigation in both themes.

Signed ARM64 APK built successfully:
`build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`
Size: 19,690,353 bytes (18.8 MiB).
Native manifest: com.dhanush.outflow, versionName 1.0.3, versionCode 2004
(Flutter ARM64 split offset 2000 plus build number 4).
Signature verification passed with the existing release SHA-1:
0A:97:22:C0:86:9D:00:93:6E:62:A7:20:0B:7A:74:40:85:EE:25:16.
SHA-256: 56A1FC59AF9C056971B5DD1DE02E141D149BAF7929671B422FC6194D8396156A.

No device runtime or native Google/Supabase acceptance test was possible.
The build retains existing non-blocking plugin Kotlin migration/font-tree-shaking
warnings. No dependencies or Android toolchain versions were changed.
