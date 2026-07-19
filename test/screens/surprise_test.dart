import 'package:finance_planner_mobile/core/format.dart';
import 'package:finance_planner_mobile/screens/surprise/surprise_flow.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/harness.dart';

/// A trivial host screen with a button that opens the surprise flow, so the
/// sheet is pushed from a context that lives below the AppState provider.
class _Host extends StatelessWidget {
  const _Host();
  @override
  Widget build(BuildContext context) => Center(
        child: ElevatedButton(
          onPressed: () => showSurpriseFlow(context),
          child: const Text('open'),
        ),
      );
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
}

/// Drives step 1 (name + amount + category) and taps "See Impact".
Future<void> _openToImpact(WidgetTester tester) async {
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();

  await tester.enterText(find.byType(TextField).first, 'Vet visit');
  // The amount CurrencyField is the second TextField in step 1.
  await tester.enterText(find.byType(TextField).at(1), '185');
  await tester.pump();

  await _tap(tester, find.text('Groceries'));
  await _tap(tester, find.text('See Impact'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('renders preview data after See Impact', (tester) async {
    await pumpScreen(tester, const _Host());
    await _openToImpact(tester);

    expect(find.text('Confirm & Adjust Plan'), findsOneWidget);
    expect(find.text('Emergency Buffer'), findsOneWidget);
    expect(find.textContaining('150'), findsWidgets);
  });

  testWidgets('covered line updates when a suggestion is toggled off',
      (tester) async {
    await pumpScreen(tester, const _Host());
    await _openToImpact(tester);

    // Both suggestions pre-checked → cumulative take of 185 fully covers.
    expect(find.text('Covered ${euro(185)} of ${euro(185)}'), findsOneWidget);

    // Uncheck Emergency Buffer (150) → covered drops to Leisure's 35.
    await _tap(tester, find.text('Emergency Buffer'));
    expect(find.text('Covered ${euro(35)} of ${euro(185)}'), findsOneWidget);
  });

  testWidgets('Confirm records surpriseApply with the checked moves',
      (tester) async {
    final api = FakeApi();
    await pumpScreen(tester, const _Host(), api: api);
    await _openToImpact(tester);

    await _tap(tester, find.text('Confirm & Adjust Plan'));
    await tester.pumpAndSettle();

    final apply = api.calls.firstWhere((c) => c.startsWith('surpriseApply'));
    // Emergency Buffer (24) gives 150, Leisure (15) gives 35.
    expect(apply, contains('amount: 150.0, fromCategoryId: 24'));
    expect(apply, contains('amount: 35.0, fromCategoryId: 15'));
    expect(find.text('Plan updated'), findsOneWidget);
  });

  testWidgets('Skip logs with no moves', (tester) async {
    final api = FakeApi();
    await pumpScreen(tester, const _Host(), api: api);
    await _openToImpact(tester);

    await _tap(tester, find.text('Skip — just log it'));
    await tester.pumpAndSettle();

    final apply = api.calls.firstWhere((c) => c.startsWith('surpriseApply'));
    expect(apply, contains(':[]'));
    expect(find.text('Plan updated'), findsOneWidget);
  });

  testWidgets('apply error surfaces an ErrorBanner', (tester) async {
    final api = FakeApi()..throwOnMutation = true;
    await pumpScreen(tester, const _Host(), api: api);
    await _openToImpact(tester);

    await _tap(tester, find.text('Confirm & Adjust Plan'));
    await tester.pumpAndSettle();

    expect(find.text('Test failure'), findsOneWidget);
    // Still on step 2 (did not advance to the done screen).
    expect(find.text('Plan updated'), findsNothing);
  });

  testWidgets('editing a take above the available amount clamps it',
      (tester) async {
    await pumpScreen(tester, const _Host());
    await _openToImpact(tester);

    final field = find.descendant(
      of: find.byKey(const ValueKey('take-24')),
      matching: find.byType(TextField),
    );
    await tester.enterText(field, '500');
    await tester.pump();

    final tf = tester.widget<TextField>(field);
    expect(tf.controller!.text, '150');
  });
}
