> Phase 8 update (owner approved): normal startup now requires Google/Supabase
> configuration. The OUTFLOW_DEMO launch flag is removed; any preview instructions
> below are historical. Android ID com.dhanush.outflow is owner-approved and must
> match Google Android OAuth clients. See docs/RELEASE_GUIDE.md (RELEASE_GUIDE.md
> from this directory) for signing and release gates. No live backend acceptance
> is implied by implementation or unit tests.

# Outflow backend setup — Phase 6

The code is implemented; external setup has **not** been performed. The owner
must complete these dashboard steps. No website, purchased domain, Firebase,
Play Store listing, SMS, or phone authentication is needed. Android is supported
in this phase; iOS OAuth and signing configuration remain future work.

## 1. Create Supabase and apply the migration

1. In the [Supabase dashboard](https://supabase.com/dashboard), create a project
   on the Free plan. Choose a region and strong database password. Keep the
   password outside the application and repository. Wait for provisioning.
2. In the project's Connect dialog or Settings → API/Data API, copy the HTTPS
   **Project URL**. In Settings → API Keys copy the **publishable** key beginning
   `sb_publishable_`. Do not copy a secret key, legacy service-role key, database
   password, or connection string into Flutter.
3. Open SQL Editor and run
   [202612120001_outflow_cloud.sql](../supabase/migrations/202612120001_outflow_cloud.sql)
   **once**, as the project database administrator. It is transactional; fix a
   reported error before retrying a failed transaction. An already successful
   migration must not be rerun. Teams using Supabase CLI can apply the same
   versioned migration through their normal linked-project migration workflow.
4. Verify `profiles`, `expenses`, and `zero_spending_days` in Table Editor, with
   RLS enabled. Keep `private` out of the Data API's exposed schemas. Do not
   disable RLS or grant anonymous access to make a client error disappear.
5. In Authentication → Sign In / Providers → Google, copy the callback URL shown
   by Supabase, normally `https://<project-ref>.supabase.co/auth/v1/callback`.
   Use the exact dashboard value in Google Cloud below.

## 2. Configure Google Cloud (owner action)

1. Create/select a project in [Google Cloud Console](https://console.cloud.google.com/).
   Open Google Auth Platform. Complete Branding with app name **Outflow**, your
   support email, and developer contact email. A custom website is not needed
   for this native personal-use setup; do not invent a website or domain.
2. Select the audience. For a personal Gmail account use **External**. While
   publishing status is **Testing**, add your own Google email and every other
   permitted tester under Audience → Test users. Internal is only appropriate
   for an eligible Google Workspace organization. Request only basic sign-in
   identity (`openid`, email, profile); no banking or financial scopes.
3. Clients → Create client → **Web application**, named `Outflow Supabase`.
   Add the exact Supabase callback URL from step 1 as an **Authorized redirect
   URI**. No JavaScript origin is needed for the Android native flow. Save the
   Web client ID and client secret. The secret goes only into Supabase's Google
   provider settings; it never goes into Flutter, JSON launch files, or source.
4. Create another client → **Android**. The inspected application ID in
   `android/app/build.gradle.kts` is **`com.example.outflow`**. Enter that exact
   package name and the signing certificate's SHA-1 from the next section.
   Changing the package ID later requires updating the OAuth client too.
5. Obtain the debug certificate fingerprint in PowerShell. If Java's keytool is
   on PATH, run:

   ```powershell
   keytool -list -v -keystore "$env:USERPROFILE\.android\debug.keystore" -alias androiddebugkey -storepass android -keypass android
   ```

   Otherwise, use Android Studio's existing bundled tool without changing Java:

   ```powershell
   & 'C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe' -list -v -keystore "$env:USERPROFILE\.android\debug.keystore" -alias androiddebugkey -storepass android -keypass android
   ```

   Copy the **SHA1** line into the Android OAuth client. These commands read an
   existing certificate; they do not build Android or touch the NDK. If the
   keystore is absent, obtain the fingerprint from the actual signing key used
   for your APK; do not enter a made-up fingerprint.
6. Debug and release certificates have separate SHA-1 values. This project's
   existing release build currently uses the debug signing configuration. An
   APK signed that way needs the debug SHA-1. Before using a dedicated release
   key, create/register its own Android OAuth client with the same package name
   and the release key's SHA-1 (`keytool -list -v -keystore '<path>' -alias '<alias>'`,
   allowing an interactive password prompt). Future Play App Signing would need
   the Play signing certificate too. Signing/Gradle changes are outside Phase 6.

## 3. Finish Supabase Google provider settings

Enable Google in Authentication → Sign In / Providers. Enter the **Web OAuth
client ID first**, followed by the Android client ID in the provider's accepted
client IDs list (comma-separated where the dashboard requests it). Add other
signing-client IDs only when actually registered. Enter the **Web client secret**
in Supabase's server-side secret field, and save. Leave nonce verification
enabled for this Android flow.

Flutter uses the **Web** client ID as `serverClientId`, asks native Google Sign-In
for an ID token, then calls Supabase `signInWithIdToken(provider: google)`.
The Android OAuth client associates package + signing SHA-1 with the same Google
project. No `google-services.json`, Firebase plugin, Android intent filter, or
browser callback scheme is required by this native implementation. The Supabase
callback URL belongs to the Web credential/provider configuration; the app does
not host it. Keep unused sign-in providers disabled for this Google-only product.

## 4. Configure and launch Flutter

From the project root in PowerShell:

```powershell
Copy-Item config/example.json config/local.json
```

Edit `config/local.json` with your real project URL, publishable key, and Web
OAuth client ID. It is ignored by Git. Configuration keys are exactly:

| Key | Value |
| --- | --- |
| `SUPABASE_URL` | HTTPS Supabase project URL |
| `SUPABASE_PUBLISHABLE_KEY` | `sb_publishable_…` public client key |
| `GOOGLE_WEB_CLIENT_ID` | Web OAuth client ID ending `.apps.googleusercontent.com` |

```powershell
flutter pub get
flutter run --dart-define-from-file=config/local.json
```

Individual `--dart-define=KEY=value` flags work too. These values are client
configuration, readable from an APK; they are not an authorization boundary.
RLS and the verified signed-in session enforce access. Never use a privileged
key here. Missing/invalid configuration shows a startup error rather than demo
data. Real accounts always start empty; there is no sample-data import.

An explicit, non-release development preview is available with
`flutter run --dart-define=OUTFLOW_DEMO=true`. It skips Supabase and authentication,
is visibly labeled, and keeps data only in memory. Release builds reject this
flag. Automated UI tests explicitly opt into previews or inject test gateways.

The existing NDK r28c issue remains out of scope. If Android build fails there,
report that failure; do not reinstall tooling, regenerate platform files, or
change Gradle/AGP/Kotlin/Java as part of backend setup.

## 5. Verify on a device and in a disposable backend

1. Sign in with an allowed Google test account. Confirm its real name/avatar
   appear, its profile row exists, and Home shows an empty history initially.
2. Add, edit, move, and delete expenses; mark/remove zero days. Check all screens
   agree. Creating/moving an expense removes a zero marker atomically; deleting
   the last expense leaves the old date **unrecorded**, never implicitly zero.
3. Pull down Home/History/Analytics to refresh. Background/foreground the app,
   restart it, and verify session restoration and cloud records. No local
   expense database or offline mutation queue exists.
4. Disconnect networking: refresh/save must show an error, preserve the draft,
   and never claim a save succeeded without a confirmed response. Reconnect and
   retry; the form retains its UUID so an ambiguous earlier commit does not
   create another expense. Discarding a draft intentionally ends that retry.
5. Switch to a second Google account. Verify the prior account's financial
   rows, form draft, filters, selected chart days, and navigation are gone.
   Switch back; cloud records should load again. Sign out and relaunch to check
   secure-session removal. Test cancellation, wrong SHA-1, expired sessions,
   and token refresh as part of device acceptance.
6. Run [security.sql](../supabase/tests/security.sql) in a **disposable test
   project**, as database administrator. It creates two synthetic auth users
   inside a rolled-back transaction and changes to real `authenticated`/`anon`
   database roles for access checks. A successful run ends with `ROLLBACK` and
   no exceptions. Do not use production user IDs or administrative role queries
   as evidence that client RLS works.
7. Follow [concurrency test instructions](../supabase/tests/README.md) for
   simultaneous sessions. These scripts are prepared, not executed in this
   workspace: no live backend credentials or running local PostgreSQL were
   available. A rollback-only SQL test cannot prove concurrency by itself.

## Data and security design

All financial RPCs run as the caller with RLS. Each public table has separate
owner SELECT/INSERT/UPDATE/DELETE policies. Anonymous access and inherited broad
table privileges are revoked; authenticated users get CRUD only, not TRUNCATE.
Ownership, IDs, and creation metadata are immutable on updates. Cascade deletes
follow removal of an Auth user. Email stays in Supabase Auth.

A private owner revision row serializes financial writes in database triggers,
including direct table writes. Expense writes and marker removal share one
transaction; zero writes reject existing expenses. Under repeatable-read,
conflicting revision updates abort rather than trust stale snapshots. Deadlocks
or serialization failures may reject a concurrent request; refresh and retry
the same form UUID. There is no automatic offline retry queue. Internal trigger
helpers use fixed search paths, validate `auth.uid()`, and cannot be executed by
client roles. Only the non-data date helper is callable from caller-role RPCs.

Amounts are BIGINT paise, bounded to the existing product limit. Selected dates
are SQL DATE and stay calendar dates; system timestamps are TIMESTAMPTZ/UTC.
RPCs send the device's UTC offset (validated within -12 to +14 hours) so the
server can enforce today's local date without converting selected dates to UTC.
Direct DML without an offset uses UTC today. The offset is not proof of location;
clients can select any supported offset, but cannot write arbitrarily future days.

The snapshot RPC returns both financial tables in one statement, avoiding mixed
versions and the default REST row limit. This intentionally fetches the complete
personal ledger; server pagination/range aggregates may be needed for very large
histories in a future approved phase. Realtime is not enabled.

The SDK persists its session through `flutter_secure_storage` adapters; the app
does not write tokens to application preferences or logs. Android backup is
disabled to avoid restoring encrypted sessions without their device keys. In
memory, each account owns an independent Riverpod container and router. Changing
identity disposes its ledger, queries, draft widgets, and navigation; cloud
repositories also reject responses after their owning identity changes.

## Troubleshooting and references

- Developer/configuration errors usually mean package name, APK signing SHA-1,
  Web client ID, or provider client IDs disagree. Check the actual installed APK
  certificate; debug and release fingerprints are not interchangeable.
- Consent blocked while Testing: add the account as a test user in Google Auth
  Platform. Provider verification failures: verify Google is enabled in Supabase,
  all client IDs belong to the intended project, and the Web secret is correct.
- Database permission errors: confirm the migration was applied and the session
  belongs to the expected project. Do not replace the publishable key with an
  administrative key. Network failures require connectivity and a manual retry.

API decisions follow [Supabase Google authentication](https://supabase.com/docs/guides/auth/social-sign-in/auth-google),
[Dart ID-token sign-in](https://supabase.com/docs/reference/dart/auth-signinwithidtoken),
[Dart initialization](https://supabase.com/docs/reference/dart/initializing),
[PostgreSQL RLS guidance](https://supabase.com/docs/guides/database/postgres/row-level-security),
and the [Google Sign-In Android package documentation](https://pub.dev/packages/google_sign_in_android).
