# VieDay UI implementation

Based on UI/UX Pro Max's Personal Finance Tracker product match,
Minimalism & Swiss Style, app shell pattern, and Flutter/UX search results.
The generated MASTER.md is the recommendation record; this file records
the app-specific adaptation.

- Primary navy / trust blue, semantic emerald (paid), amber (due soon), red (overdue).
- Solid surfaces, not backdrop blur. Offline-first, no remote fonts or imagery.
- Material 3 system font with tabular money figures, 4/8 dp rhythm.
- Mobile: five destinations (overview, bills, calendar, analytics, settings).
  History remains accessible in settings; desktop displays all six.
- Desktop: sidebar, constrained content width, split dashboard summary and
  grouped list. Mobile: stack cards, full-width list with responsive text.
- Essential states are always described in text, not color only; native controls
  supply keyboard focus, press feedback, and Android 48 dp touch targets.
- Product screen, not a marketing landing page; avoid fake badges, hero art,
  glass effects, and nonfunctional decorations. Use system typeface rather than
  the generated Caveat/Quicksand recommendation for clearer offline numerals.

- v0.6.1: payment editor fullscreen below 700 dp, fixed save footer, optional sections collapsed; searchable category and cycle choice sheets, amount input live VND grouping. Desktop keeps centered dialogs.
