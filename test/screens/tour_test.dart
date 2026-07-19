import 'package:finance_planner_mobile/models/models.dart';
import 'package:finance_planner_mobile/screens/tour.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';
import '../helpers/harness.dart';

/// A button that opens the help tour, so we can drive it through a real
/// [showHelpTour] call inside the app chrome.
class _TourLauncher extends StatelessWidget {
  const _TourLauncher();

  @override
  Widget build(BuildContext context) => Center(
        child: ElevatedButton(
          onPressed: () => showHelpTour(context),
          child: const Text('open'),
        ),
      );
}

/// Rebuilds the fixture bundle with a patched settings JSON (e.g. tour_seen).
MonthBundle bundleWith(Map<String, dynamic> settingsPatch) {
  final base = fixtureBundle();
  return MonthBundle(
    month: base.month,
    settings: Settings.fromJson({
      'mode': base.settings.mode,
      'framework': base.settings.framework,
      'needs_pct': base.settings.needsPct,
      'wants_pct': base.settings.wantsPct,
      'savings_pct': base.settings.savingsPct,
      'onboarded': base.settings.onboarded,
      'surprise_alert_pct': base.settings.surpriseAlertPct,
      'tour_seen': base.settings.tourSeen,
      'persons': [
        for (final p in base.settings.persons) {'id': p.id, 'name': p.name},
      ],
      ...settingsPatch,
    }),
    incomes: base.incomes,
    totalIncome: base.totalIncome,
    incomeByPerson: base.incomeByPerson,
    categories: base.categories,
    buckets: base.buckets,
    instalments: base.instalments,
    tentative: base.tentative,
    expenses: base.expenses,
    unallocated: base.unallocated,
    closed: base.closed,
  );
}

void main() {
  Future<void> openTour(WidgetTester tester, {FakeApi? api}) async {
    await pumpScreen(tester, const _TourLauncher(), api: api);
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('opens on the first slide', (tester) async {
    await openTour(tester);
    expect(find.text('Every euro has a bucket'), findsOneWidget);
  });

  testWidgets('Next advances through all five slides', (tester) async {
    await openTour(tester);

    expect(find.text('Every euro has a bucket'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Plan a month in minutes'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Surprises don’t break the plan'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Zoom out anytime'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('You’re ready'), findsOneWidget);

    // Last slide swaps the nav for the two finish buttons.
    expect(find.text('Try the surprise flow'), findsOneWidget);
    expect(find.text('Start exploring'), findsOneWidget);
    expect(find.text('Next'), findsNothing);
  });

  testWidgets('Back returns to the previous slide', (tester) async {
    await openTour(tester);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Plan a month in minutes'), findsOneWidget);

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Every euro has a bucket'), findsOneWidget);
  });

  testWidgets('Skip closes the tour', (tester) async {
    await openTour(tester);
    expect(find.text('Every euro has a bucket'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Every euro has a bucket'), findsNothing);
  });

  testWidgets('injects the framework name into slide 1 copy', (tester) async {
    final api = FakeApi()
      ..onMonthBundle = (m) => bundleWith({'framework': '70/20/10'});
    await openTour(tester, api: api);
    expect(
      find.textContaining('the 70/20/10 framework'),
      findsOneWidget,
    );
  });

  testWidgets('records tour_seen on close when it was false', (tester) async {
    final api = FakeApi()
      ..onMonthBundle = (m) => bundleWith({'tour_seen': false});
    await openTour(tester, api: api);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(
      api.calls.any((c) => c.startsWith('updateSettings:') && c.contains('tour_seen: true')),
      isTrue,
      reason: 'closing an unseen tour should persist tour_seen: true',
    );
  });

  testWidgets('does not record tour_seen when already seen', (tester) async {
    final api = FakeApi(); // fixture has tour_seen: true
    await openTour(tester, api: api);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(api.calls.where((c) => c.startsWith('updateSettings:')), isEmpty);
  });
}
