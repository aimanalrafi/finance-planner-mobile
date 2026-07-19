# Finance Planner Mobile — "Fiscal Harmony"

Native iOS/Android companion app (Flutter) for the [finance-planner](https://github.com/aimanalrafi/finance-planner) web app. It is a **client of the same server API**, so the phone and the browser always see the same data: same login, same budgets, same history.

## Features (parity with the web app)

- Login against the self-hosted server (session kept in the iOS Keychain / Android Keystore; server URL configurable on the login screen)
- Onboarding: solo/household, budgeting framework (50/30/20, 70/20/10, zero-based, pay-yourself-first, custom), first incomes
- Home: month progress, planned vs actual, bucket cards with live percentages, harmony score, recent activity
- "Something came up?" surprise flow with animated impact gauge and reallocation suggestions
- Planning: income sources, remaining-to-allocate bar, per-category budgets, instalments with pips, yearly/recurring schedules, tentative expenses, buffer, advisor insight, log-expense FAB
- Review: month chips, net position + budget health, bucket deltas (savings logic inverted), surprise list, month close-out with rollover/save/ignore, year view with table + chart
- Settings: household toggle, framework switcher, category management, impact alerts, replayable app tour, sign out
- Animated 5-slide startup help tour (mirrors the web wizard; `tour_seen` synced server-side)

## Design

"Fiscal Harmony" design system: deep navy / emerald / amber palette, Hanken Grotesk + JetBrains Mono (bundled as assets — fully offline), 16px rounded cards, pill chips, tonal depth. Mirrors the Stitch mockups used for the web app.

## Development

Requires the Flutter SDK (stable channel).

```bash
flutter pub get
flutter analyze
flutter test               # unit + widget tests (self-contained, FakeApi)
flutter run                # device/simulator; use Server settings on the login screen
```

### Live API contract test

Validates the typed `ApiClient` against a real server (run the web repo's server locally with test credentials first):

```bash
CONTRACT_BASE_URL=http://localhost:3780 \
CONTRACT_EMAIL=test@test.de CONTRACT_PASSWORD=testpass123 \
flutter test test/contract --tags contract
```

## iOS notes

- `Info.plist` carries an App Transport Security exception because the server currently speaks plain HTTP on a raw IP. Remove `NSAllowsArbitraryLoads` once the server is behind HTTPS.
- No Apple Developer account is wired up yet. When it exists: set the team in Xcode (`ios/Runner.xcworkspace` → Signing & Capabilities), then `flutter build ipa` and upload to TestFlight. CI already proves the iOS build compiles (`flutter build ios --no-codesign` on a macOS runner, every push to `main`).

## Architecture

```
lib/
  core/       theme (FH tokens), month helpers, € formatting, icon map
  models/     typed models mirroring the server API
  api/        ApiClient (session cookie handling) + secure token store
  state/      AppState (auth + current month bundle, ChangeNotifier)
  widgets/    shared UI (cards, progress bars, segmented, currency field, sheets)
  screens/    login, onboarding, home, planning, review, settings, surprise, tour
test/
  helpers/    FakeApi + fixture bundle shared by all widget tests
  core/       unit tests · screens/  widget tests · contract/  live API test
```

State is a single `AppState` (provider): the viewed month's `MonthBundle` is refetched after every mutation, mirroring the web app's data flow; stale responses from fast month-switching are discarded.
