> Phase 8 update (owner approved): normal startup now requires Google/Supabase
> configuration. The OUTFLOW_DEMO launch flag is removed; any preview instructions
> below are historical. Android ID com.dhanush.outflow is owner-approved and must
> match Google Android OAuth clients. See docs/RELEASE_GUIDE.md (RELEASE_GUIDE.md
> from this directory) for signing and release gates. No live backend acceptance
> is implied by implementation or unit tests.

# Outflow development guide

Outflow ("Know where it goes.") is a premium, focused manual personal expense tracker.
Android is the initial target; iOS is a future target. Dart and Flutter, Riverpod,
GoRouter, and Supabase/PostgreSQL with Google Sign-In form the stack.
Read docs/PROJECT_SPEC.md and docs/DESIGN_SYSTEM.md before changing behavior.

## Development rules
- Phases 1–7 are implemented. Phase 7 was explicitly approved. Do not proceed to
  Phase 8 without explicit approval. Read docs/PHASE_7_SETUP.md for development mode
  and pending external setup; Google configuration is deferred at the owner's request.
- Inspect existing code and configuration first. Preserve unrelated features and user edits.
- Do not recreate the project or platform files or change Flutter, Gradle, AGP, Kotlin,
  Java, or NDK configuration to solve unrelated environment problems.
- Do not download or reinstall NDK r28c. Report environment blockers.
- No secrets or API keys in source, logs, or tests.
- Add dependencies only for a concrete current requirement; keep the lockfile current.
- Use the Material library supported by this installed SDK (material_ui). Avoid deprecated APIs.

## Architecture
- Feature-first: lib/features/<feature>/presentation, adding domain and data layers
  only when they have real responsibilities. Do not create empty scaffolding.
- app owns application composition and router; core owns reusable tokens, themes,
  components, constants, and utilities when needed.
- Keep domain code independent of Flutter and Supabase client types.
- Repositories encapsulate remote storage; providers wire dependencies.
  Presentation must not issue database queries directly.
- Riverpod owns shared state and dependency lifetimes; GoRouter owns navigation.
  Preserve destination state through the indexed shell.
- Authentication gets its own feature when implemented; do not add fake sessions.

## Naming and implementation
- snake_case files, UpperCamelCase types, lowerCamelCase members.
- Meaningful names, null safety, immutable inputs, const constructors where practical.
- Keep widgets focused and reusable. Do not add interfaces, code generation, or
  abstractions without a current need.
- Put style values in centralized tokens/themes; use theme colors in widgets.
- Respect safe areas, scrolling, text scaling, screen widths, and semantics.

## Design
- Follow DESIGN_SYSTEM.md: bundled Manrope, owner-approved ink/indigo palette, 4/8px spacing,
  restrained borders/shadows, consistent radii, customized Material controls.
- Support system light/dark appearance. Phase 2 permits explicitly labeled temporary demo
  expenses from one in-memory repository. Never present them as real user data or
  independently invent totals, chart values, comparisons, or transaction counts.
- Unrecorded days and explicitly marked zero-spending days are distinct states.

## Product restrictions
No automatic expense detection, SMS reading/authentication, bank integration,
automatic UPI detection, income, investments, loans, cryptocurrency, wallets, or
permanent local expense databases. No unnecessary finance features.
Phase 1 must not connect Supabase, implement Google auth, expense CRUD, local expense
storage, real analytics, or database migrations.
Phases 3–5 added expense CRUD, History, annual heatmap, and Analytics. Phase 6
authorizes Google authentication, Supabase cloud storage, RLS, and minimal Internet
metadata. No budget management, AI advice, or unrelated permissions are authorized.

## Dashboard rules
- Money uses integer paise; format using the shared Indian currency formatter.
- Use device-local calendar dates, Monday-start weeks, and calendar months.
- Daily states are recorded, confirmed zero, unrecorded, and future. An empty day is
  never silently zero. Compare only confirmed days; never invent percentages.
- Derive every dashboard value from the same immutable ledger snapshot.
- Repository enforces zero-day rules for past dates/today, including expense conflicts,
  even when UI controls are disabled. Home's today action also checks date rollover.
  Future dates cannot be changed. Demo confirmations reset on process restart.
- Clock refreshes on resume and at least once per minute; repositories must not
  regenerate demo records when the date changes.
- Respect reduced motion and retain chart selection/tab scroll state.

## Expense, History, and Analytics rules
- The single application-level expenseLedgerProvider owns the observable snapshot.
  Home's original provider names are compatibility aliases, not separate state.
- ExpenseRepository handles CRUD and zero-day mutation atomically. Saving an expense
  removes a conflicting zero-day marker only on success. Deleting/moving the final
  expense leaves the old day unrecorded. Never silently create zero markers.
- Preserve IDs and createdAt on edits; updatedAt is UTC metadata. occurredAt is local
  expense date/time. Cloud records require userId; it is optional only for demo/test records.
- Expense amount limit: ₹99,99,999.99; notes: 280 characters, trimmed. Use exact
  decimal parsing into paise. Do not parse money through double.
- Category/payment stable IDs live in expense.dart; centralized icon/color mapping
  in category_style.dart and theme tokens must be reused across screens.
- Protect dirty forms on close/back/tab switches. Guard duplicate async writes.
- HistoryQuery/HistoryResult implement combined search and filters; CalendarRange
  and SpendingPeriod own local inclusive boundaries. Never duplicate date logic.
- Annual heatmap has Monday columns/seven weekday rows, four integer spending
  thresholds, and explicit unrecorded/zero/future markers. Intensity is not a score.
- Analytics calculations live in analytics/domain. Averages use known days only;
  coverage is known/eligible elapsed days. Null trend totals are missing, not zero.
- Chart ratios may use doubles for geometry, but monetary totals/averages use integer
  arithmetic. Display rounded paise averages; percentages use integer basis points.
- Period comparisons require records in both windows, exclude future days, align
  elapsed windows, suppress percentage change against zero, and disclose coverage.

## Validation and future agents
Run flutter pub get, dart format lib test, flutter analyze, and flutter test.
Resolve code failures before handing off. Test behavior: navigation, state retention,
theme handling, accessibility/layout, and reusable state/action widgets as appropriate.
Never restore the counter test or test only implementation details.
Do not repeatedly attempt Android builds around known NDK failures.
Document changed files, dependency choices, validation, and limitations. Stop after
the approved scope; propose the next phase and wait for approval.


## Phase 6 cloud rules
- Production requires compile-time URL, publishable key, and Google Web client ID.
  Actual config/local.json is ignored. Never put privileged keys/secrets in the app.
- Demo data is only for explicit non-release OUTFLOW_DEMO previews and tests.
  Real accounts start empty; never automatically upload sample entries.
- Auth restoration owns splash/route protection. Each identity owns a fresh independent
  Riverpod container and router; sign-out/account changes dispose all previous state.
- SDK session persistence uses the secure storage adapter. Never log tokens or rows.
  No permanent local expense DB, offline write queue, or unconfirmed save claims.
- Use Supabase repositories and caller-role RPCs; presentation must not query tables.
  One cloud snapshot drives every financial screen. Refresh on pull/resume and writes.
- Stable form UUIDs survive retry after ambiguous network failure; reset only after
  success/discard. All repository responses must still belong to the active identity.
- Database triggers serialize owner writes through a private revision row. Preserve
  atomic expense/zero invariants, RLS USING/WITH CHECK, immutable owner/IDs/creation
  metadata, fixed definer search paths, and restricted table/function grants.
- DATE values are local calendar selections; TIMESTAMPTZ values are UTC metadata.
  Never convert selected dates through UTC. Money is BIGINT paise with existing limits.
- New migrations must be additive once applied. Do not rewrite deployed migrations.
  Current initial migration has not been applied by this agent.
- Test auth lifecycle, account isolation, stale responses, serialization, retry IDs,
  refresh ordering, errors, and existing financial workflows. Live SQL/RLS and native
  Google acceptance require a configured backend/device; mocks do not establish them.
- Keep external dashboard setup manual and document exactly what remains unverified.

## Phase 7 settings and privacy rules
- Explicit non-release preview permits development without Google credentials. Never
  weaken production authentication/RLS or create fake Google accounts for preview.
  Profile must disclose that no account is connected and disable cloud/account actions.
- Device appearance is global. Expense category/payment/threshold preferences are
  locally persisted per account UUID; preview has a separate key. These are settings,
  never a financial database. Keep settings logic separate from widgets.
- Apply defaults only to new untouched forms, never edited records or dirty drafts.
  Heatmap thresholds must be positive and strictly increasing; money stays INR/paise.
- Export fresh caller-owned data, using proper CSV quotes/UTF-8/CRLF and spreadsheet
  formula protection, including leading whitespace/control prefixes. Use scoped
  document saving, no broad storage permission or maintained export archive.
- Bulk financial deletion is transactional, serialized per caller, and never removes
  another user, profile, or Auth account. Require explicit typed confirmation.
- Account deletion is server-only, targets verified caller identity, requires recent
  OAuth AMR authentication, and fails closed without deployment or suitable claims.
  Never use refreshed iat alone as recent auth or put service credentials in Flutter.
- Preserve deployed migrations. The owner reports initial database setup is applied;
  add only new migrations. Live SQL, Edge, OAuth, and device acceptance remain pending.
- Keep docs/PRIVACY.md and in-app privacy information consistent with actual behavior.
