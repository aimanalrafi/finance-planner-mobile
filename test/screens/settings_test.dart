import 'package:finance_planner_mobile/screens/onboarding_screen.dart';
import 'package:finance_planner_mobile/screens/settings_screen.dart';
import 'package:finance_planner_mobile/widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/harness.dart';

void main() {
  group('SettingsScreen', () {
    testWidgets('renders the primary person and active framework from fixture',
        (tester) async {
      await pumpScreen(tester, const SettingsScreen());

      expect(find.text('Guppy'), findsOneWidget);
      expect(find.textContaining('50/30/20'), findsWidgets);
      expect(find.text('Primary account'), findsOneWidget);
    });

    testWidgets('toggling Impact Alerts records updateSettings', (tester) async {
      final api = FakeApi();
      await pumpScreen(tester, const SettingsScreen(), api: api);

      // Fixture has surprise_alert_pct: 5 (on) → toggling writes 0.
      await tester.ensureVisible(find.byType(Switch));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      expect(
        api.calls.any((c) =>
            c.startsWith('updateSettings') &&
            c.contains('surprise_alert_pct')),
        isTrue,
        reason: 'expected an updateSettings call with surprise_alert_pct',
      );
    });

    testWidgets('framework change flow records updateSettings framework',
        (tester) async {
      final api = FakeApi();
      await pumpScreen(tester, const SettingsScreen(), api: api);

      await tester.ensureVisible(find.text('Change'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Change'));
      await tester.pumpAndSettle();

      // Pick a different framework, then save.
      await tester.ensureVisible(find.text('70/20/10'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('70/20/10'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save strategy'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save strategy'));
      await tester.pumpAndSettle();

      expect(
        api.calls.any((c) =>
            c.startsWith('updateSettings') && c.contains('70/20/10')),
        isTrue,
        reason: 'expected an updateSettings call selecting 70/20/10',
      );
    });

    testWidgets('framework save error surfaces an ErrorBanner', (tester) async {
      final api = FakeApi();
      await pumpScreen(tester, const SettingsScreen(), api: api);

      await tester.ensureVisible(find.text('Change'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Change'));
      await tester.pumpAndSettle();

      api.throwOnMutation = true;
      await tester.ensureVisible(find.text('Save strategy'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save strategy'));
      await tester.pumpAndSettle();

      expect(find.byType(ErrorBanner), findsOneWidget);
    });
  });

  group('OnboardingScreen', () {
    testWidgets('walking a solo setup records updateSettings onboarded:true',
        (tester) async {
      final api = FakeApi();
      await pumpScreen(tester, const OnboardingScreen(), api: api);

      // Step 0 → Welcome.
      await tester.tap(find.text('Get Started'));
      await tester.pumpAndSettle();

      // Step 1 → Household. Name prefilled as 'Guppy'; stay solo, continue.
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // Step 2 → Framework (50/30/20 default is valid), continue.
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // Step 3 → Income, finish.
      await tester.tap(find.text('Finish setup'));
      await tester.pumpAndSettle();

      final call = api.calls.firstWhere(
        (c) => c.startsWith('updateSettings'),
        orElse: () => '',
      );
      expect(call, contains('onboarded: true'));
      expect(call, contains('solo'));
    });
  });
}
