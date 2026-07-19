# Mobile screen-builder contract

Repo: `/home/wheego/Personal/finance-planner-mobile` (Flutter, iOS-first). The Flutter SDK is at `~/.local/flutter/bin` — export it onto PATH for every command: `export PATH="$HOME/.local/flutter/bin:$PATH"`.

This app is a native client of the finance-planner web API. The web app's UI is the reference implementation; the Stitch design mockups are at `/home/wheego/Personal/finance-planner/design/stitch_brief_based_design_project/*/screen.png` — VIEW the PNG for your screen. The web implementation (for behavior reference, NOT to copy verbatim) is under `/home/wheego/Personal/finance-planner/app/(tabs)/` and `/home/wheego/Personal/finance-planner/components/`.

## Hard rules
- ONLY create/edit files assigned to you. Never touch `lib/core/*`, `lib/models/*`, `lib/api/*`, `lib/state/*`, `lib/widgets/*`, `lib/shell.dart`, `lib/main.dart`, `pubspec.yaml`, or `test/helpers/*`. Extra helpers go in YOUR directories.
- Read these files FIRST: `lib/core/theme.dart` (FH palette + text styles), `lib/widgets/common.dart` (FHCard, FHProgressBar, FHSegmented, CurrencyField, parseAmount, FHChip, showFHSheet, ErrorBanner), `lib/widgets/month_switcher.dart`, `lib/models/models.dart`, `lib/api/api_client.dart` (every endpoint method), `lib/state/app_state.dart`, `lib/core/months.dart`, `lib/core/format.dart` (euro(), pct()), `lib/core/icon_map.dart` (iconFor(name), pickableIcons), `test/helpers/harness.dart` + `test/helpers/fixtures.dart`.
- State: `context.watch<AppState>()` → `.bundle` (MonthBundle?), `.month`, `.setMonth()`, `.refresh()`, `.settings`, `.loading`, `.error`. After ANY mutation call `await context.read<AppState>().refresh()`.
- API: `context.read<AppState>().api` — typed methods; they throw `ApiException(message)` — catch and show `ErrorBanner`.
- Money: ALWAYS `euro(n)` + `FH.mono` style. Bucket tones: needs=FH.navy, wants=FH.emerald, savings=FH.amberSoft/FH.amber (same as web).
- Category icons: `Icon(iconFor(c.icon))`.
- Household: `settings.isHousehold`; owner tags 'p1'/'p2'/'joint' rendered as `FHChip(settings.ownerLabel(tag))`; hide all owner UI in solo mode.
- Screens are plain widgets placed inside the shell (header + bottom nav already exist). Each tab body should be a `RefreshIndicator` + `ListView`/`SingleChildScrollView` with `padding: EdgeInsets.fromLTRB(20, 16, 20, 40)`.
- Modals: use `showFHSheet(context, title: ..., builder: ...)`. Sheets containing forms manage their own local state via `StatefulBuilder` or a dedicated StatefulWidget.
- Dart style: `flutter analyze` must be CLEAN for your files (zero infos/warnings). No new dependencies.

## Tests (required)
Write widget tests in `test/screens/<yourarea>_test.dart` using `pumpScreen(tester, YourScreen())` and `FakeApi` from `test/helpers/harness.dart` (fixture data documented there — July 2026 household: income 5.420, Rent 1400/1400, Groceries 550/123.45, Travel with 300 instalment + 85 tentative, buffer 150, surprise expense "Beanie Vet Emergency" 185). Cover at minimum: renders key data from fixture; one mutation flow records the right `FakeApi.calls` entry; an error path shows ErrorBanner (set `api.throwOnMutation = true`).
Run: `flutter test test/screens/<yourarea>_test.dart` and `flutter analyze` — both must pass. Other agents work in parallel; ignore their failures, never edit their files.

## API cheat sheet (mirror of the web contract)
- monthBundle(month) → MonthBundle {settings, incomes, totalIncome, incomeByPerson, categories: CategoryMonth[planned, autoPlanned, actual, tentativeTotal, totalPlanned, instalmentItems, recurringItems], buckets: BucketSummary[planned, actual, targetPct, ...PctOfIncome], instalments (active, monthly/paidCount/months/endMonth), tentative, expenses, unallocated, closed}
- updateSettings({mode, framework ('50/30/20'|'70/20/10'|'zero'|'pyf'|'custom'), needs_pct, wants_pct, savings_pct, surprise_alert_pct, onboarded, tour_seen, persons: [{id:1|2, name}]})
- addIncome(month, personId, name, amount) / updateIncome(id, name:, amount:) / deleteIncome(id)
- categories(includeArchived:) / addCategory({bucket, name, icon, owner_tag?, is_buffer?, invest_type?}) / updateCategory(id, {...any, archived}) / deleteCategory(id) → {archived: true} when it had history
- setPlans(month, {categoryId: planned}) bulk upsert / copyPlan(from, to)
- addExpense({month, category_id, name, amount, spent_on?, owner_tag?, tentative?, surprise?, note?}) / updateExpense(id, {tentative: false} to confirm) / deleteExpense(id)
- addInstalment({name, icon?, category_id, total, months 1-120, start_month, owner_tag?}) / updateInstalment / deleteInstalment
- recurring() / addRecurring({name, icon?, category_id, amount, schedule 'annual'|'quarterly'|'semester'|'custom', due_months [1..12], owner_tag?}) / updateRecurring / deleteRecurring
- surprisePreview(month, categoryId, amount) → SurprisePreview {bucketPlanned, bucketActualBefore/After, overflow, suggestions[{categoryId, categoryName, bucket, remaining, take}]}
- surpriseApply(month:, name:, categoryId:, amount:, ownerTag:, moves: [(fromCategoryId:, amount:)])
- yearSummary(year) → 12× YearMonthSummary
- closeInfo(month) → (closed, unspent[UnspentItem]) / closeMonth(month, [(categoryId:, action: 'rollover'|'save'|'ignore', amount:)]) / reopenMonth(month)

## Behavior notes (match the web app)
- Suggestions/instalment "auto" amounts are committed money — display with an AUTO amber chip, not editable.
- Tentative items: dashed-style card (`FHCard(dashedStyle: true)`), checkbox confirms (updateExpense tentative:false).
- Bucket % coloring: compare live % of income vs targetPct.
- Surprise expenses show red amounts; savings bucket delta colors are INVERTED in review (over target = good/green).
