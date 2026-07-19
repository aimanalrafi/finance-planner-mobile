import 'package:finance_planner_mobile/screens/planning_screen.dart';
import 'package:finance_planner_mobile/widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/harness.dart';

Finder get _mainList => find.byType(Scrollable).first;

Future<void> _scrollTo(WidgetTester tester, Finder f,
    {Finder? scrollable}) async {
  await tester.scrollUntilVisible(
    f,
    300,
    scrollable: scrollable ?? _mainList,
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('renders total income and category names from the fixture',
      (tester) async {
    await pumpScreen(tester, const PlanningScreen());

    // Total income 5.420 is near the top.
    expect(find.textContaining('5.420'), findsWidgets);
    expect(find.text('Planning July'), findsOneWidget);

    // Categories live further down inside the (expanded) bucket cards.
    await _scrollTo(tester, find.text('Rent'));
    expect(find.text('Rent'), findsOneWidget);
    await _scrollTo(tester, find.text('Groceries'));
    expect(find.text('Groceries'), findsOneWidget);
  });

  testWidgets('editing a planned value and saving records setPlans',
      (tester) async {
    final api = FakeApi();
    await pumpScreen(tester, const PlanningScreen(), api: api);

    // Open the plan edit sheet for Rent (category id 1).
    await _scrollTo(tester, find.byKey(const ValueKey('plan-1')));
    await tester.tap(find.byKey(const ValueKey('plan-1')));
    await tester.pumpAndSettle();

    // Change the planned amount and save the draft.
    await tester.enterText(find.byType(TextField).last, '1500');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    // The floating Save Plan pill commits the dirty draft.
    await tester.tap(find.textContaining('Save Plan'));
    await tester.pumpAndSettle();

    expect(
      api.calls.any((c) => c.startsWith('setPlans') && c.contains('1500')),
      isTrue,
      reason: 'setPlans should be called with the new planned value',
    );
  });

  testWidgets('confirming a tentative expense records updateExpense',
      (tester) async {
    final api = FakeApi();
    await pumpScreen(tester, const PlanningScreen(), api: api);

    await _scrollTo(
        tester, find.byKey(const ValueKey('confirm-tentative-9')));
    await tester.tap(find.byKey(const ValueKey('confirm-tentative-9')));
    await tester.pumpAndSettle();

    expect(
      api.calls.any((c) =>
          c.startsWith('updateExpense:9') && c.contains('tentative: false')),
      isTrue,
    );
  });

  testWidgets('adding an instalment records addInstalment', (tester) async {
    final api = FakeApi();
    await pumpScreen(tester, const PlanningScreen(), api: api);

    await _scrollTo(tester, find.text('Add instalment'));
    await tester.tap(find.text('Add instalment'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'New Laptop');
    await tester.enterText(find.byType(TextField).at(1), '900');
    await tester.pumpAndSettle();

    final saveBtn = find.widgetWithText(FilledButton, 'Add instalment');
    await _scrollTo(tester, saveBtn, scrollable: find.byType(Scrollable).last);
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    expect(api.calls.any((c) => c.startsWith('addInstalment')), isTrue);
  });

  testWidgets('a mutation error surfaces an ErrorBanner', (tester) async {
    final api = FakeApi()..throwOnMutation = true;
    await pumpScreen(tester, const PlanningScreen(), api: api);

    await _scrollTo(
        tester, find.byKey(const ValueKey('confirm-tentative-9')));
    await tester.tap(find.byKey(const ValueKey('confirm-tentative-9')));
    await tester.pumpAndSettle();

    expect(find.byType(ErrorBanner), findsWidgets);
  });
}
