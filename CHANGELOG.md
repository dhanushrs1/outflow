## 1.0.3+4

- Simplified sign-in layout with accessible privacy information.
- Preserve secure sessions on temporary refresh failures; remove forced Google sign-out before sign-in.
- Distinguish safe Google/Supabase error categories without exposing raw server responses.
- Live Google/Supabase exchange still requires device verification.

# Changelog

## 1.0.2+3 - Current UI build

- Include current workspace UI and SVG asset updates.
- Correct the quick-add amount limit reference to the shared expense limit.
- Rebuild from cleared project outputs and tooling caches.
- Keep release symbols in separate versioned directories.

## 1.0.1+2 - Google sign-in diagnostics

- Show a visible notice when Google account selection returns without a session.
- Explain explicit Android OAuth configuration failures and retain retry access.
- Add release certificate/package troubleshooting and cancellation UI regression coverage.
- Google Cloud registration and native account acceptance still require owner verification.

## 1.0.0+1 — first release preparation

- Manual INR expenses with integer-paise calculations and cloud-backed CRUD.
- Home, transaction history, annual activity heatmap, and spending analytics.
- Explicit zero-spending days, distinct from unrecorded days.
- Google authentication, secure session persistence, and account-scoped state.
- Appearance/default preferences, protected CSV export, and data/account management.
- Authentication-only launch, approved Android identity com.dhanush.outflow,
  provisional launcher/splash branding, and private release signing configuration.
- Indexed daily totals, linear history grouping, and lazy transaction rendering.

This entry records implemented functionality, not release acceptance. Live backend,
Google/device verification and owner-provided signing remain separate release gates.
