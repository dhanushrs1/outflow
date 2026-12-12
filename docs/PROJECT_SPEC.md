> Phase 8 update (owner approved): normal startup now requires Google/Supabase
> configuration. The OUTFLOW_DEMO launch flag is removed; any preview instructions
> below are historical. Android ID com.dhanush.outflow is owner-approved and must
> match Google Android OAuth clients. See docs/RELEASE_GUIDE.md (RELEASE_GUIDE.md
> from this directory) for signing and release gates. No live backend acceptance
> is implied by implementation or unit tests.

# Outflow product specification

## Product
Name: Outflow. Tagline: Know where it goes.
A professional personal expense tracker for understanding spending through manual
recording, history, visual analytics, and daily spending activity. Default currency:
Indian Rupee (₹). Initial target: Android; future target: iOS.

## Stack and architecture
Flutter and Dart with null safety; Riverpod for shared state/dependency composition;
GoRouter for routing and retained destination state. Backend: Supabase,
PostgreSQL, Google Sign-In with persistent sessions, and user-specific PostgreSQL
Row Level Security. No permanent local expense database.
Feature-first separation of presentation, domain, and data when needed; no empty
layers or excessive abstraction. app owns composition/routing; core owns shared UI
and theme. Features: authentication, home, expenses, history, analytics, profile.
Authentication/domain/data are implemented in Phase 6.

## Complete product requirements (future unless included in an approved phase)
- Manual expense entries: amount, category, payment method, date, optional notes.
- Daily, weekly, monthly spending summaries and transaction history.
- GitHub-inspired daily spending activity heatmap.
- Explicit zero-spending day marking; unrecorded is never assumed to mean zero.
  Preserve that distinction in database models, summaries, heatmap legends, and UI.
- Date filtering, daily spending summaries, zero-spending day management.
- Category distribution, monthly trends, daily averages, highest spending category,
  highest spending day, payment method breakdown.
- Google authentication with persistent login sessions.
- Cloud expense storage in Supabase with PostgreSQL RLS isolating each user's data.
- User information, preferences, theme settings, account management.
- Light and dark themes and accessible responsive layouts.

## Navigation
Five destinations in order: Home, History, Add Expense, Analytics, Profile.
A custom bottom bar uses a prominent centered plus action for Add Expense.
GoRouter retains state where appropriate. Home offers a quick path to recording.

## Screen responsibilities
Home: today's spending, weekly/monthly summaries, recent transactions, quick recording.
History: transactions, activity heatmap, date filters, daily totals, zero-day management.
Add Expense: amount, category, payment method, date, optional notes, save.
Analytics: categories, monthly trends, averages, highest category/day, payment methods.
Profile: user details, Google authentication, preferences, themes, account management.

## Strict exclusions
No automatic detection, SMS reading or SMS authentication, bank integration,
automatic UPI detection, income tracking, investment tracking, loan management,
cryptocurrency, wallet management, unnecessary financial features, or permanent
local expense databases. Recording remains manual and focused.

## Phase 1 deliverables and boundaries (completed)
- Root AGENTS.md and source-of-truth product/design documents.
- Compatible current-phase dependencies: Riverpod and GoRouter. Bundle Manrope
  rather than introducing runtime font fetching. Retain SDK-supported Material UI.
- Replace counter with Outflow entry point, ProviderScope, GoRouter, light/dark themes,
  centralized color/type/spacing/radius tokens, app name, hidden debug banner.
- Shared primary/secondary buttons, card, section heading, screen container, custom
  bottom bar, loading/empty/error states.
- Five navigable screen foundations only. Honest explanatory placeholders; no
  simulated financial records, working forms, or completed production screen designs.
- No Supabase connection, tables, Google auth, expense CRUD, real analytics,
  local expense storage, API keys, or fake authentication.
- Current theme follows system appearance. User preference persistence belongs later.
- Phase 2 was subsequently approved below.

## Phase 2: Home dashboard (approved and implemented)
The Home foundation is replaced with a demo dashboard. The existing indexed
GoRouter shell and other four destinations are preserved. No new packages.

Sections, in order:
1. Contextual greeting, Alex (explicit demo identity), profile avatar linking to
   Profile, and persistent sample-data disclosure.
2. Forest-green today's spending overview: INR total, local date, expense count,
   daily status, and absolute rupee comparison with yesterday only when both days
   are confirmed (expense records or explicitly zero).
3. Responsive weekly/monthly total cards, side by side when space permits.
4. Monday–Sunday spending bars with current-day highlighting, selectable inspection,
   weekday labels, short animations, and four distinct labeled daily states.
   Narrow/enlarged-text layouts wrap day targets into rows rather than shrinking
   touch targets. Future/unrecorded days are markers, not zero-value bars.
5. Add Expense navigation and zero-day confirmation. The latter is disabled with
   an explanation when expenses exist or the day is already confirmed. Cancel does
   nothing; confirmation updates the shared in-memory ledger and shows feedback.
6. Up to five recent expenses sorted by timestamp, with category icons, title/category,
   payment method, date/time, amount, and View all navigation to History.

Data architecture:
- Shared pure-Dart Expense, ExpenseCategory, PaymentMethod, DailySpendingStatus,
  ExpenseLedger, and asynchronous ExpenseRepository contract live under expenses/domain.
- DemoExpenseRepository owns a single immutable ledger snapshot in memory. Its
  relative-date fixtures include records, confirmed zero days, and unrecorded gaps.
  Fixtures are seeded once per repository lifetime, not on clock changes.
- Expense amounts are positive integer paise; snapshots reject contradictory
  expense/zero-day states. Zero-day writes recheck that the requested date is today
  and has no expenses, then replace the snapshot atomically in the demo repository.
- Riverpod composes repository, async ledger controller, clock, and derived dashboard
  summary. All totals/counts/chart/recent rows derive from the same records.
- Local calendar date normalization, calendar-day offsets, Monday weeks, calendar
  months, and future-day exclusion are explicit. The clock refreshes every minute
  and on app resume; a zero confirmation refreshes the clock before validating.
- Future Supabase repositories can replace the demo contract. Production writes must
  also enforce authorization and zero-day consistency transactionally on the backend.

Supported states: recorded spending, no records today (with earlier history),
confirmed zero today, entirely empty history, loading, recoverable error.
Empty ledgers show actual zero recorded totals and an unrecorded label plus a first
expense prompt; they never show seeded statistics. Tests inject clock/repositories
for deterministic state coverage, without adding debug controls to the product UI.

No backend, Google auth, permanent storage, full Add Expense form, History,
Analytics, or Profile implementation. No Android/toolchain changes or builds in
this phase. Navigation to those screens intentionally lands on their foundations.
Phases 3–5 were subsequently approved below.

## Visual requirements
Premium, minimal fintech character; generous whitespace, subtle shadows, clean
icons, rounded corners, strong hierarchy, accessible contrast, responsive layout,
and purposeful restrained motion. No excessive gradients, glassmorphism, decorative
elements, oversized cards, or generic uncustomized Material styling.
See DESIGN_SYSTEM.md for exact tokens and standards.

## Environment boundaries
Preserve existing upgraded project and Kotlin DSL Android configuration.
Do not reinstall Flutter, recreate project/platform files, change Gradle/AGP/Kotlin
versions or Java configuration, install NDK, or introduce Groovy Gradle duplicates.
Only minimal display metadata changes are permitted. Treat the reported Android
NDK r28c download issue as an environment blocker if encountered; do not repair it
during this phase or repeatedly attempt Android builds.

## Quality and acceptance
Meaningful names, small widgets, const where practical, no deprecated APIs,
no scattered hardcoded styles, SafeArea/system inset support, scalable layers.
Run flutter pub get; dart format lib test; flutter analyze; flutter test.
Replace counter tests with foundation behavior tests. Resolve code errors/failures.
Report implementation, created/modified files, dependencies, architecture,
validation, blockers, and recommended next phase. Stop after the approved phase.


## Phases 3–5: unified in-memory application (approved and completed)

These phases supersede the earlier phase boundaries above. Home's layout and the
five-branch GoRouter shell are preserved; Add Expense, History, and Analytics now
shared the same mutable demo session. Profile remained a foundation in those phases.
Phase 6 below supersedes their authentication and cloud restrictions.

### Shared architecture and repository
- Expense domain now includes stable category/payment IDs, positive integer paise,
  local expense date/time, optional trimmed note, UTC createdAt/updatedAt, and optional
  future userId. New categories: Travel and Personal Care. Bank Transfer is a payment
  label only; no payment credentials or bank integration.
- One ExpenseRepository supports load/create/update/delete/markZero/removeZero.
  DemoExpenseRepository replaces immutable snapshots atomically in memory. IDs are
  unique within the demo session; editing retains ID/createdAt. A future authenticated
  Supabase repository must supply persistent IDs, ownership, RLS, and transactional rules.
- expenseLedgerProvider and ExpenseLedgerController live under expenses/application;
  all screens observe this single async state. Home's previous provider names alias
  the shared providers for compatibility. Writes are guarded against concurrent submission.
- Expense writes reject future dates, invalid paise, oversized notes, and missing IDs.
  Saving onto a zero-spending date atomically removes its marker. Moving/deleting
  the last expense returns its old day to unrecorded. Zero marking/removal accepts
  past dates and today; marking rejects days with expenses. Future dates are read-only.
- Demo seed data is distinct from future production storage and is seeded once.
  Manual entries and zero-day edits reset on process restart. No permanent database.

### Phase 3 — Add, edit, details, delete
- One reusable AddExpenseScreen supports creation, query-prefilled dates, and edit IDs.
- Dominant rupee amount entry, decimal keyboard, exact parsing, positive amounts,
  maximum two decimal places, and maximum ₹99,99,999.99.
- Accessible adaptive icon/category grid, single-choice payment chips, local date picker
  (past/today), optional multiline note (280 characters), inline validation.
- Save locks submission, keeps drafts on failure, updates all shared state, shows
  feedback, resets the create form, and returns to Home or the edited details view.
- Zero-day conflict is explained before saving. Draft confirmation protects close,
  system back, and bottom-tab departure. Keyboard resizes the screen; content scrolls.
- Root GoRouter details/edit routes show amount/category/payment/date/note and edit/
  destructive delete actions. Delete requires confirmation and reports failures.
- Shared ExpenseTransactionRow is reused by Home, History, and daily details. Category
  colors/icons are centralized and IDs remain independent of display names.

### Phase 4 — History and annual activity
- Header, period selector (week/month/last month/year/all time/custom), annual heatmap,
  selected-period summary, search/filter controls, date-grouped transaction rows.
- CalendarRange uses inclusive local dates and UTC calendar components only to count
  days safely across daylight-saving changes; date offsets use calendar constructors.
- Annual overview runs from the day after the clamped prior-year anniversary through
  today, plus padded partial weeks. Monday-first columns, seven weekday rows, month/
  weekday labels, today's border, horizontally scrollable with today initially visible.
  The annual overview is independent of the selected transaction period and labeled.
- Recorded spending has four deterministic thresholds: ₹0.01–250, >250–500,
  >500–1,000, >1,000 (integer paise). Unrecorded is neutral, confirmed zero is a green
  outlined check, future is muted/cross-marked. Color intensity represents amount only.
- Date details show status/total/count/transactions; eligible unrecorded dates can be
  marked zero or opened in Add Expense. Zero markers can be removed or replaced by
  a successful expense save. Future details offer no editing actions.
- Search covers category/note/payment/title. Category/payment/minimum/maximum filters
  combine with the selected date range. Filters have Apply/Clear, active labels/count,
  result count, and empty-result messaging. Zero-day counts refer to the date period,
  independent of category/payment/search matching.
- Date headings descend; rows sort consistently by expense timestamp, then creation
  timestamp and ID. Group totals match visible rows. Loading/errors support retry.

### Phase 5 — Analytics
- Periods: week/month/last month/last 3 months/last 6 months/year/all time/custom.
  Three/six-month windows include the current month to date and preceding months.
  All time begins at the earliest expense or confirmed zero date, ending today.
- Overview: total, transaction count, average per recorded day (spending plus confirmed
  zero days only), and average transaction. A tooltip/dialog explains the known-day
  denominator. No denominator means no average; monetary averages round to paise
  using integer arithmetic.
- Trend: daily buckets up to 31 eligible days, Monday-aligned weekly buckets through
  120 days, calendar-month buckets beyond that. Partial edge buckets are clamped.
  Null totals mean no known records; confirmed zero is distinct. Partially recorded
  aggregates disclose known/eligible days. No lines interpolate across missing data.
- Custom lightweight trend and donut charts support point/category selection, readable
  labels/legends, INR values, reduced motion, scrolling/responsive sizing, and semantic
  descriptions. Category list is an accessible selection alternative to donut touch.
- Category totals sorted descending; zero-spend categories omitted. Donut center shows
  total. Category amounts/percentages/progress and payment amounts/percentages/counts
  derive only from selected records. Category styles are shared with entry/history.
- Deterministic insights: highest category/day, largest expense, most-used payment
  method, transaction average, confirmed zero days. Ties resolve consistently.
  Recording coverage is shown separately from spending activity; no AI or judgments.
- Coverage = unique spending days + confirmed zero days divided by eligible elapsed
  calendar days. Future/unrecorded days are never known days; multiple daily entries
  do not inflate coverage.
- Comparison: week versus corresponding elapsed previous week, month versus previous
  month, year versus prior-year elapsed days; 3/6-month windows use corresponding
  previous blocks, custom ranges use adjacent equal-length windows. All-time and
  windows lacking known days suppress comparison. Short prior months cap elapsed
  windows; partial-month current comparison is also capped and explicitly dated.
  Full calendar months may differ in length. Absolute/percentage differences are
  labeled recorded totals; previous zero disables percentage change. Incomplete
  recording coverage is disclosed and never described as evidence of lower spending.
- Empty, zero-only, loading, and error states avoid invented spending statistics.

### Validation and current limits
Deterministic tests cover parsing, CRUD, metadata, atomic zero conflicts, duplicate
submissions, unsaved changes, shared-state updates, combined filters, leap years,
year boundaries, thresholds, percentages, averages, missing trends, coverage,
comparisons, form/details workflows, chart interactions, responsive light/dark
layouts, and reduced motion.

The above describes the completed pre-cloud phases. Phase 6 below supersedes
those phases’ backend/authentication restrictions. Permanent local expense storage,
budget, bank/wallet/income/investment features, SMS permissions, and AI advice remain excluded.
No Android builds/runtime claims in these phases; the reported NDK issue and all
toolchain configuration remain outside scope. Large remote datasets will need
server-side pagination/aggregation when a production repository is introduced.


## Phase 6 — Supabase, native Google authentication, cloud persistence
Approved scope implemented in code. External project/OAuth configuration and live
acceptance are owner actions documented in BACKEND_SETUP.md. Phase 7 was subsequently approved below.

- Initialize Supabase from SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY, and
  GOOGLE_WEB_CLIENT_ID using compile-time defines. Missing/invalid configuration
  renders a clear startup error. Real config is ignored; placeholders are versioned.
- Native Google account selection exchanges the ID token through Supabase. No
  website/domain, Firebase, store publication, phone, SMS, or email/password flow.
  Handle cancellation, errors, restoration, expiry/refresh, sign-out, and switching.
- Secure SDK session persistence, restoration splash, protected routes, and an
  independent provider container/router per identity. No prior-account data,
  filters, form drafts, or chart state may survive into a different identity.
- Production expense and profile repositories use Supabase; seeded in-memory data
  requires an explicit non-release preview or test override. New accounts are empty.
- Public profiles contain auth-owned UUID, display_name, avatar_url, and timestamps.
  Email stays in Auth. Authenticated name/avatar replace the temporary header identity.
- Expenses contain UUID, auth user_id, BIGINT amount_paise, stable category/payment
  IDs, DATE expense_date, nullable trimmed note, and UTC creation/update timestamps.
- Zero markers contain UUID, auth user_id, DATE spending_date, creation timestamp,
  and unique user/date constraint. Foreign keys cascade from auth.users. Indexes
  support owner/date/category/payment access; checks preserve existing product limits.
- All owned tables enforce separate owner CRUD RLS policies. Reject anonymous reads
  and writes, ownership/identity/creation changes, broad TRUNCATE grants, unsupported
  categories/payments, invalid amounts/notes, and future local-date mutations.
- Database triggers serialize all owner mutations, including direct DML. Creating or
  moving an expense removes a zero marker in the same transaction. Zero marking on
  an expense day fails, even concurrently. Deleting the final expense never creates
  a marker. Serialization/deadlock conflicts abort safely and require manual retry.
- Caller-role RPCs return an atomic snapshot used by Home, History, entry, and
  Analytics. Refresh on pull, foreground, and confirmed writes. No Realtime needed
  in this phase. Prevent stale reads from replacing later write results.
- Stable expense request UUIDs prevent duplicate creation on retries. Preserve failed
  drafts, show offline errors, never silently queue changes or claim unconfirmed saves.
  No permanent local financial storage; temporary in-memory snapshots are acceptable.
- Version SQL migrations and prepare role-based two-user RLS and simultaneous-write
  tests. Mock tests cover auth/routing/storage contracts/isolation/serialization and
  all prior UI/domain workflows. Live database/device checks remain separate.
- Keep existing Android Kotlin DSL/toolchain. Only Internet permission and disabling
  encrypted-session backup were added. The known NDK issue remains out of scope.

## Phase 7 — Profile, preferences, settings, and account management

Approved and implemented in code. Google setup is deferred by the owner; explicit
non-release preview supports development without a client ID. Production still
requires real authentication and user-specific RLS. Phase 8 is not approved.

- Profile displays actual Auth name, available HTTPS image with initials fallback,
  email, provider, and creation date when available. Preview displays no fake
  account identity or lifetime account totals; cloud/account actions are disabled.
- Compact lifetime overview derives record count, paise spending total, unique
  spending days, and confirmed zero days from the shared authenticated ledger.
- System/light/dark appearance applies immediately and persists device-wide.
  Account-scoped payment/category defaults (including no default) and validated,
  positive, strictly increasing heatmap thresholds persist as non-sensitive settings.
  Preferences never store financial rows. Preview uses a separate settings key.
- New untouched expense forms use the defaults. Editing existing records and dirty
  forms preserves their values. History intensity uses current saved thresholds.
  INR remains the only supported currency; there is no conversion.
- Export fetches fresh owned records and saves UTF-8 CSV through a scoped document
  picker. Include ID/date/decimal-INR/category/payment/note/UTC timestamps, plus a
  separate zero-date export. Quote/escape all fields, preserve Unicode/multiline
  text, and neutralize spreadsheet formulas, including whitespace/control prefixes.
  No broad storage permission or maintained export archive is introduced.
- Delete all data requires typed confirmation and an owner-serialized transactional
  RPC deleting both financial tables while retaining Auth/profile. Return the shared
  empty snapshot only after confirmation; failures never simulate success.
- Delete account requires typed confirmation and a server Edge Function. Auth verifies
  bearer identity, the target is the verified caller, recent OAuth AMR is required,
  and admin deletion cascades to personal rows. A refreshed JWT iat alone is not
  recent authentication. Missing deployment, expired/recent-auth failures, and server
  errors remain visible; no service credentials enter Flutter.
- Confirm sign-out/account switching and discard user-specific in-memory state.
  Device appearance remains global; account defaults remain isolated in storage.
- About includes Outflow branding, a concise description, runtime package version,
  open-source licenses (including bundled Manrope), and factual privacy information.
- docs/PRIVACY.md describes implemented behavior, exports, local non-sensitive
  settings, secure sessions, cloud deletion, third-party copies, and preview limits.
- New migration 202612120002 is additive; the initial deployed migration is unchanged.
  Edge deployment, both live SQL security checks, native document saving, and Google
  device acceptance remain manual. See PHASE_7_SETUP.md.
