> Phase 8 update (owner approved): normal startup now requires Google/Supabase
> configuration. The OUTFLOW_DEMO launch flag is removed; any preview instructions
> below are historical. Android ID com.dhanush.outflow is owner-approved and must
> match Google Android OAuth clients. See docs/RELEASE_GUIDE.md (RELEASE_GUIDE.md
> from this directory) for signing and release gates. No live backend acceptance
> is implied by implementation or unit tests.

# Outflow design system

## Direction
Premium, calm financial clarity. Minimal layouts, generous whitespace, clear
hierarchy, clean rounded Material icons, restrained borders/shadows.
Tagline: Know where it goes. Default currency: Indian Rupee (₹).
Phases 1–5 established screen foundations and manual financial workflows. Phase 6
uses authenticated identity and cloud data; samples are explicit development previews. Never show
account balances, income, wallet information, or unlabeled mock financial data.
Avoid excessive gradients, glassmorphism, decorative clutter, oversized cards,
unnecessary animation, and uncustomized Material controls.

## Semantic palette
| Role | Light | Dark |
| --- | --- | --- |
| Primary | #4F46E5 | #B8AEFF |
| Accent | #B86524 | #F2B878 |
| Background | #F5F5FB | #10101B |
| Surface | #FFFFFF | #1B1B2B |
| Primary text | #202035 | #F5F3FF |
| Secondary text | #66677D | #AEACC3 |
| Border | #E2E2F0 | #33334A |
| Error | #DC2626 | #F87171 |

Source: lib/core/theme/tokens.dart; ThemeData maps roles to ColorScheme.
Use white on the light primary; dark background on dark primary. Amber is
a highlight, not small body text on light backgrounds. Do not rely on color alone
for status or selection. Unrecorded and zero-spending states require explicit labels.

## Typography
Bundled Manrope variable font, licensed under SIL OFL (assets/fonts/OFL.txt).
Fallback: Roboto, Arial, sans-serif. No runtime font download.
- Financial amounts: 36px, weight 800, line height 1.2.
- Screen title: 28px, weight 800, line height 1.3.
- Section heading: 18px, weight 700, line height 1.4.
- Intro/body large: 16px, weight 400, line height 1.6.
- Body: 14px, weight 400, line height 1.6.
- Small labels: 12px, weight 600, line height 1.4.
- Button labels: 14px, weight 700.
Preserve text scaling; never force financial values into clipped fixed-height boxes.

## Layout tokens
4px base / 8px rhythm: 4, 8, 16, 24, 32, 48.
Screen padding 24; card padding 24; content maximum width 640.
Control minimum height 48. Radius: controls 16; cards 24.
No fixed screen heights. Scroll content; respect SafeArea and bottom system insets.
Keep the nav bar outside scrolling content and responsive to text scaling.

## Components
- PrimaryButton: filled primary, contrasting text, 48 minimum height.
- SecondaryButton: outlined, themed text/border, matching control radius/padding.
  Null callback is disabled; never present nonfunctional enabled controls.
- AppCard: surface, 1px border, radius 24, subtle shadow (primary 4%, blur 16,
  vertical offset 4). Size to content.
- SectionHeading: titleMedium; separate sections using token spacing.
- ScreenContainer: brand eyebrow, title, intro, scrollable constrained content.
- Bottom navigation: Home, History, centered plus/Add, Analytics, Profile.
  Center action uses primary fill; selected icon/text and semantics indicate state.
  Touch targets at least 48px, tooltips and accessible destination labels.
- LoadingState: labeled progress and live region.
- EmptyState: icon, heading, explanatory message; never imply unrecorded means zero.
- ErrorState: error icon, readable message, optional actionable retry.

## Themes and behavior
System theme in Phase 1, with separate explicit light/dark palettes. Use theme roles
in components. Phase 7 preferences retain a system option alongside explicit light/dark.
Use native ink/focus feedback; respect reduced-motion preferences when adding
animation. Do not animate purely for decoration. Retain tab scroll/navigation state.
Test small screens and large text, keyboard/system insets, both themes, selected
semantics, and contrast before expanding production screens.

## Home dashboard standards (Phase 2)
- One ink overview (#27234D in both themes), with
  #F5F3FF foreground and #D1CBEE secondary text. The amount is the strongest element.
  DashboardTokens centralizes these semantic colors and chart dimensions.
- Header greets a demo user with a circular initial avatar; no notification icon.
  Disclose "Demo dashboard · Sample data only" before financial information.
- Period totals use the shared card. Stack when width/text scale prevents a
  comfortable two-column arrangement. Never add unsupported growth percentages.
- Weekly chart uses custom widgets: recorded bars, check-circle for confirmed zero,
  dash for unrecorded, outlined circle for future. Labels and inspectable descriptions
  communicate status independently of color. Highlight today and the selected date.
- Day targets stay at least 48px in width/height; the seven days wrap into rows on
  narrow screens or larger text rather than clipping or scaling text down.
- Recent expenses are rows with consistent 48px icon containers and subtle dividers.
  On narrow/large-text layouts, amounts move below row details. No per-row cards.
- Quick actions use shared buttons, an explicit zero-day confirmation dialog, and
  snackbar feedback. Explain disabled zero-day controls when expenses exist.
- Short transitions: 220ms amount/selection/status/bar updates; 320ms entrance fade.
  Disable custom transition durations when system reduced-motion is enabled.
- Preserve scroll and selected chart date across tab switches; refresh the date on
  resume/minute ticks and reset chart selection to today when the local day changes.


## Entry, History, and Analytics (Phases 3–5)
- Preserve the Home hierarchy; reuse transaction rows and centralized category
  icon/color pairs across entry, history, details, and category analytics.
- CategoryTokens supplies restrained, theme-specific semantic colors. Stable domain
  IDs are independent of palette order and labels. Selection uses check/border and
  semantics, not color alone. Payment choices never request account details.
- Expense amount uses display typography with a rupee prefix. Category tiles wrap
  into 1–3 columns according to width/text scale; payment chips wrap. Errors are inline and readable. Forms scroll,
  respect the keyboard, and disable save while pending. Use confirmation dialogs for
  draft loss, deletion, and zero-day mutations; destructive actions use error color.
- History uses one vertical scroll view; only the annual heatmap scrolls horizontally.
  HeatmapTokens defines 48px targets with 32px inner cells, expanding with text scale.
  Monday-first seven-row calendar, month/weekday labels, clear annual range, today's
  border, and a date picker alternative make dates inspectable.
- Heatmap palettes: light #DCFCE7/#86EFAC/#F2B878/#166534; dark
  #193B28/#236143/#2F9B60/#B8AEFF. Outlined green checks distinguish confirmed zero;
  neutral cells mean unrecorded, muted crossed cells mean future. The legend and
  accessible descriptions include meaning and amount/intensity independently of color.
- Keep period controls consistent across History/Analytics. Show applied date ranges,
  filter counts, search counts, and helpful empty results. Do not wrap each expense
  in a card. Long notes truncate in rows and remain fully visible in details.
- Analytics uses a clear total, compact averages, custom selectable trend bars,
  category donut with total in center, accessible selectable category list/progress,
  and payment progress rows. AnalyticsTokens centralizes chart dimensions.
- Trend gaps are dash markers, confirmed zero uses a check, and partial aggregates
  disclose recording coverage. Use labels/tooltips and a live selected-point summary.
  Scroll data points at comfortable widths rather than shrinking text.
- Donut categories use the same category styles as the form and rows. Keep monetary
  values readable at enlarged text sizes; lists give an alternative to chart gestures.
- Separate recording consistency from spending volume. Show neutral comparison copy
  and coverage caveats; never celebrate or criticize a spending intensity or change.
- Reuse short motion tokens. Disable entrance/bar/donut transitions under reduced
  motion. No continuous decorative animation. Loading progress remains functional.


## Phase 6 authentication and cloud states
Preserve existing financial screens. Sign-in uses Outflow branding, a restrained
brand mark, tagline, concise description, Continue with Google, disabled/loading
feedback, readable error text, and a short factual privacy reassurance. No carousel
or additional onboarding. Use existing typography, spacing, radii, and both themes.
Keep startup restoration visually separate from sign-in to prevent login flashing.
Use authenticated display name and available HTTPS avatar, with initials/person
fallback. Profile shows identity/email, switch account, sign-out, and device theme
behavior. Do not promise account deletion or preferences that are not implemented.
Only explicit development previews show demo labels. Cloud loading/errors never
show sample financial values. Failed saves retain the draft; success appears only
after a confirmed cloud response. Pull-to-refresh works on Home, History, Analytics;
foreground refresh updates the shared snapshot. Accessible errors expose no raw
server payloads, tokens, or unnecessary personal data.

## Phase 7 Profile and settings
Use compact Account, Spending overview, Appearance, Expense preferences, Data &
Privacy, About, and Sign out sections. Reuse AppCard, SectionHeading, tokens, and
responsive wrapping; avoid fixed-width totals. Settings rows have leading icons,
clear titles, supporting/current values, and action indicators. Give interactive
rows a Material surface so ink remains visible inside decorated cards.
Show actual account metadata only; preview explains unavailable account actions.
Destructive actions use error color, explicit consequences, cancel actions, and
exact typed confirmation. No fake success on unavailable backend functions.
Settings dialogs scroll at enlarged text sizes. Explain thresholds as daily amount
limits, not a spending score. Apply theme immediately throughout the navigation
shell without resetting tab state. Keep errors and async status readable and
accessible. Privacy/About must not invent contact details or security guarantees.

## Phase 8 native branding

A provisional native vector southwest arrow with a green dot uses the forest
brand background. Android legacy/adaptive launchers and the static native splash
share this mark. Android 12+ uses the native splash API without an added animation.
Replace the provisional mark only with owner-approved final branding. History
uses lazy slivers while preserving the shared content width and spacing tokens.

## Owner-requested visual refresh

The owner requested replacing the green scheme. The current direction is ink and
indigo, soft lilac surfaces, restrained amber accents, and a violet intensity ramp.
The palette above supersedes historical green branding. Native launcher/splash
resources use ink #27234D and lilac #B8AEFF. Primary/on-primary and container text
come from shared semantic ColorScheme roles in both themes.

Controls use 16px corners and cards 24px. Active navigation destinations have a
subtle primary-container fill; the central add action retains a strong primary
fill. Weekly/monthly summaries and settings rows use tinted icon containers.
The dashboard uses a status capsule, exact financial amounts and no decorative
charts or invented trends. The sign-in screen groups product context in a card
and uses a full-width Google action. Focused inputs have a visible primary border.
Snackbars float above content. Existing responsive wrapping, touch targets,
reduced motion, screen state, and financial behavior are preserved.
