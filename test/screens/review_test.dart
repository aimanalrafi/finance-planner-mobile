import 'package:finance_planner_mobile/models/models.dart';
import 'package:finance_planner_mobile/screens/review/year_view.dart';
import 'package:finance_planner_mobile/screens/review_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/harness.dart';

/// Gives the test a tall viewport so the whole Review list lays out at once,
/// which keeps taps and finders simple.
void _tallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(1000, 5000);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('month view renders net position and bucket deltas', (tester) async {
    _tallView(tester);
    await pumpScreen(tester, const ReviewScreen());

    // Net position header + signed net (5.420 inflow − 2.263,45 outflow).
    expect(find.text('NET POSITION'), findsOneWidget);
    expect(find.textContaining('3.156,55'), findsWidgets);

    // Needs bucket delta: 1.523,45 actual − 2.005,08 planned = −481,63.
    expect(find.textContaining('481,63'), findsWidgets);
  });

  testWidgets('surprise list shows the month surprise expense', (tester) async {
    _tallView(tester);
    await pumpScreen(tester, const ReviewScreen());

    expect(find.text('Beanie Vet Emergency'), findsOneWidget);
  });

  testWidgets('switching to year view renders 12 columns and YTD numbers',
      (tester) async {
    _tallView(tester);
    await pumpScreen(tester, const ReviewScreen());

    await _tap(tester, find.text('Zoom to Year View'));

    // Income YTD = 7 × 5.420 = 37.940.
    expect(find.textContaining('37.940'), findsWidgets);
    expect(find.byType(YearBarColumn), findsNWidgets(12));
  });

  testWidgets('close-month flow records a closeMonth call', (tester) async {
    _tallView(tester);
    final api = FakeApi()
      ..unspentItems = [
        const UnspentItem(
          categoryId: 8,
          name: 'Groceries',
          bucket: 'needs',
          unspent: 426.55,
        ),
      ];
    final state = await pumpScreen(tester, const ReviewScreen(), api: api);

    // A past month shows the close-out prompt.
    state.setMonth('2026-06');
    await tester.pumpAndSettle();

    await _tap(tester, find.text('Close out June'));
    expect(find.text('Groceries'), findsOneWidget);

    await _tap(tester, find.text('Close Month'));

    expect(api.calls.any((c) => c.startsWith('closeMonth:2026-06')), isTrue);
  });

  testWidgets('close-out error surfaces an ErrorBanner', (tester) async {
    _tallView(tester);
    final api = FakeApi()
      ..unspentItems = [
        const UnspentItem(
          categoryId: 8,
          name: 'Groceries',
          bucket: 'needs',
          unspent: 426.55,
        ),
      ];
    final state = await pumpScreen(tester, const ReviewScreen(), api: api);

    state.setMonth('2026-06');
    await tester.pumpAndSettle();

    await _tap(tester, find.text('Close out June'));

    api.throwOnMutation = true;
    await _tap(tester, find.text('Close Month'));

    expect(find.text('Test failure'), findsOneWidget);
  });
}
