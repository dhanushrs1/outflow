> Phase 8 update (owner approved): normal startup now requires Google/Supabase
> configuration. The OUTFLOW_DEMO launch flag is removed; any preview instructions
> below are historical. Android ID com.dhanush.outflow is owner-approved and must
> match Google Android OAuth clients. See docs/RELEASE_GUIDE.md (RELEASE_GUIDE.md
> from this directory) for signing and release gates. No live backend acceptance
> is implied by implementation or unit tests.

# Outflow data handling

This describes implemented behavior, not a legal certification or a guarantee
about third-party services. Outflow is a personal-use manual expense tracker.

## Records and identity

Users enter expense amounts, categories, payment-method labels, dates, and optional
notes themselves. Outflow does not read SMS messages, connect to bank accounts,
read payment credentials, or automatically detect transactions. It adds no ads,
analytics tracking, income, investment, or bank integration.

For signed-in use, Google provides identity through Supabase Auth. Auth supplies
the available name, profile image, email, creation date, and provider. The app
displays fallbacks for unavailable information. Email stays in Auth. A Supabase
profile row contains the user's ID, display name, avatar URL, and system timestamps.
HTTPS profile images are loaded from the available image URL, contacting that host.

Expenses and explicit zero-spending markers are stored in Supabase PostgreSQL.
RLS isolates user-owned rows. Selected dates are calendar DATE values, amounts are
integer paise, and creation/update timestamps are UTC metadata. No income, balance,
bank-account number, SMS content, or investment records are collected by Outflow.

## Device storage and sessions

The Supabase SDK's session is persisted through the existing secure-storage
adapter. Tokens are not manually stored in SharedPreferences. Android backup is
disabled for the app. In-memory account state is discarded on sign-out or switch.

SharedPreferences stores only non-sensitive settings: device appearance plus
account-scoped default category, preferred payment method, and heatmap thresholds.
Preference keys include the account's UUID to keep settings separate; the preview
uses a separate key. Account preferences remain after sign-out so they can be
restored for that account. Account deletion attempts to remove its local preference
key; a storage failure does not prevent sign-out. Appearance is a device-wide choice.

There is no permanent local expense database or offline expense queue. Loaded
records are cached temporarily in memory. A failed or ambiguous network save
keeps the draft and request UUID for an explicit retry and does not report success
without a confirmed response.

## Exports

Signed-in users can fetch and export their own current cloud records to CSV.
Expense CSV contains ID, selected date, decimal INR amount, category, payment
method, note, and created/updated UTC timestamps. A separate CSV contains confirmed
zero-spending dates. Files are UTF-8 with a byte-order mark and CRLF row endings.
Quotes, commas, and multiline values are escaped. Spreadsheet-sensitive values
are prefixed with an apostrophe, including formula prefixes hidden by leading
whitespace/control characters; the exported text may therefore differ from the
original note for spreadsheet safety.

Android's document picker lets the user choose the destination without broad
storage permissions. The file-dialog plugin removes its temporary source file
after normal save/cancel/error completion. An interrupted OS process may leave
temporary private files for system cleanup; the app maintains no export archive.
User-selected exported files remain wherever the user saves or copies them.
Protect or remove these copies yourself; deleting cloud data cannot erase them.

## Deletion and account management

Sign-out and switching accounts require confirmation because unsaved drafts are
discarded. Existing cloud records remain attached to their original account.

Delete all expense data requires the typed confirmation `DELETE DATA`. A database
operation locks the authenticated owner and removes that owner's expenses and
zero-spending markers in one transaction. Auth and profile records remain.

Delete account requires `DELETE ACCOUNT`, a deployed server function, a verified
caller, and Google OAuth authentication from the previous five minutes. Token
refresh alone does not count as recent authentication. An old session must sign
out and sign in again with the same Google account before retrying. The server
derives the deletion target from the verified caller, never a client-supplied ID.
Administrative credentials remain server-side. Supabase Auth deletion cascades to
the user's profile, financial rows, and internal write-lock row. The Google account
itself is not deleted. A missing or failing function shows an error, never simulated
success. On confirmed deletion the app clears its session and account memory.

Deletion does not erase already-exported files, copies held elsewhere, or backups
maintained under the provider's retention policies. Outflow does not promise
immediate erasure from third-party backups.

## Development preview and outstanding verification

The explicitly enabled non-release preview skips Google and Supabase, labels its
sample records, and resets those records on restart. Profile shows no fake Google
identity or lifetime account totals. Account exports/deletion and cloud refresh
are disabled. Non-sensitive preview preferences can persist separately.

Google setup remains pending at the owner's request. The owner reported adding
the initial database setup. The new Phase 7 migration and account-deletion function
still require deployment and live acceptance. Mock tests do not establish that a
particular backend's RLS or account deletion has been deployed correctly.

## Android permission audit (Phase 8)

Outflow requests Internet access for Google/Supabase. Unused biometric and
fingerprint permissions contributed by a dependency are removed from the merged
manifest; Outflow does not offer biometric authentication. Secure session storage
uses its non-biometric encrypted default. There are no SMS, bank, contacts, or
broad storage permissions. Android may include an app-specific signature permission
for non-exported component receivers; it is not permission to read personal data.
