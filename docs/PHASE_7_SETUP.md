> Phase 8 update (owner approved): normal startup now requires Google/Supabase
> configuration. The OUTFLOW_DEMO launch flag is removed; any preview instructions
> below are historical. Android ID com.dhanush.outflow is owner-approved and must
> match Google Android OAuth clients. See docs/RELEASE_GUIDE.md (RELEASE_GUIDE.md
> from this directory) for signing and release gates. No live backend acceptance
> is implied by implementation or unit tests.

# Phase 7 — develop now, connect Google later

## Develop without Google

In VS Code → Run and Debug, select **Outflow — development preview (no login)**.
Or run:

```powershell
flutter run --dart-define=OUTFLOW_DEMO=true
```

No client ID or environment file is required for this development mode. Appearance,
expense defaults, threshold editing, and the existing manual expense workflows can
be developed using clearly labeled in-memory sample records. Profile does not
invent an account identity. Account exports, account deletion, and cloud actions
remain disabled until actual authentication is configured. Preview is rejected
in release builds. Your existing `config/local.json` was not edited.

## When you are ready for cloud features

1. Finish the Google setup in [BACKEND_SETUP.md](BACKEND_SETUP.md). Keep the three
   public client values in `config/local.json`, then select **Outflow — authenticated
   cloud** in VS Code or run `flutter run --dart-define-from-file=config/local.json`.
2. In Supabase SQL Editor, run
   `supabase/migrations/202612120002_outflow_data_management.sql` once, after the
   initial Phase 6 migration. Do not rerun the already-applied initial migration.
3. Deploy `supabase/functions/delete-account/` using your normal Supabase CLI
   workflow. If using npx from the project root:

   ```powershell
   npx supabase login
   npx supabase functions deploy delete-account --project-ref YOUR_PROJECT_REF --no-verify-jwt
   ```

   Review/keep `supabase/config.toml`. Gateway legacy JWT checking is disabled for
   this function because the handler verifies the bearer token against Supabase
   Auth using `getUser`. A publishable key alone cannot authorize deletion. The
   function uses Supabase's server-injected `SUPABASE_URL` and
   `SUPABASE_SERVICE_ROLE_KEY`; never copy the service-role key into Flutter.
   No custom domain, Firebase, or website is required.

Account deletion requires an actual Google OAuth sign-in in the preceding five
minutes. Signing out and back in provides that authentication. Refreshed JWT issue
time is not accepted as proof of recent sign-in. Missing OAuth AMR claims fail
closed: the handler returns 428. Check the real backend's emitted claims during
device acceptance; do not weaken the check to make an unverified token work.

## Acceptance before relying on cloud deletion

- Run `supabase/tests/security.sql` and `supabase/tests/data_management.sql` in a
  disposable Supabase database after both migrations. Both roll back their fixtures.
- Extend the two-session tests in `supabase/tests/README.md` to race the clear-data
  RPC against an expense insert for the same owner. Operations must serialize;
  neither may affect a second user's rows. Confirm rollback if a statement fails.
- Test exports on Android: multiline/Unicode notes, spreadsheet-safe content,
  save/cancel, and the selected destination. The app requests no storage permission.
- Verify a missing function reports an error, old authentication is rejected,
  and confirmed account deletion removes exactly the caller's Auth/profile/financial
  rows, signs out locally, and leaves another account unchanged.
- Test a different account and relaunch: no previous financial state or preferences
  should appear. Device appearance intentionally remains device-wide.
- Confirm export copies remain after cloud deletion; no UI promises to erase them.

The Edge policy helper has a Deno test:

```powershell
deno test supabase/functions/delete-account/deletion_policy_test.ts
```

In this workspace the pure policy test was executed with Node's TypeScript support
and a small `Deno.test` adapter. The deployed Edge handler and live SQL were not
executed. Google configuration and native device acceptance remain pending.

On this Windows environment, dependency resolution needed Windows desktop disabled
for the command because Developer Mode/symlink support is unavailable:

```powershell
$env:FLUTTER_WINDOWS = 'false'
flutter pub get
```

This is a process-local Flutter feature override for Android development, not a
change to Gradle, Kotlin, Java, NDK, or Windows system settings. No Android build or
NDK repair was attempted in Phase 7.

Implementation references: [Supabase server-side user deletion](https://supabase.com/docs/reference/javascript/auth-admin-deleteuser),
[server verification with getUser](https://supabase.com/docs/reference/javascript/auth-getuser),
[JWT authentication-method claims](https://supabase.com/docs/guides/auth/jwt-fields),
[SharedPreferences](https://pub.dev/packages/shared_preferences), and
[document-saving plugin](https://pub.dev/packages/flutter_file_dialog).
