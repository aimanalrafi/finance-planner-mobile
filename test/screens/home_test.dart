import 'package:finance_planner_mobile/models/models.dart';
import 'package:finance_planner_mobile/screens/home/harmony.dart';
import 'package:finance_planner_mobile/screens/home_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/harness.dart';

BucketSummary _bucket(String name, double planned, double actual) =>
    BucketSummary(
      bucket: name,
      planned: planned,
      actual: actual,
      targetPct: 50,
      plannedPctOfIncome: 0,
      actualPctOfIncome: 0,
    );

void main() {
  group('computeHarmonyScore', () {
    test('all buckets under plan → perfect 100', () {
      final score = computeHarmonyScore([
        _bucket('needs', 2000, 1500),
        _bucket('wants', 800, 40),
        _bucket('savings', 850, 700),
      ]);
      expect(score, 100);
    });

    test('overspending a bucket reduces the score', () {
      // wants doubled over plan → full 30-point penalty for that bucket.
      final score = computeHarmonyScore([
        _bucket('needs', 2000, 1500),
        _bucket('wants', 100, 200),
      ]);
      expect(score, 70);
    });

    test('partial overspend docks proportionally and never goes negative', () {
      final half = computeHarmonyScore([_bucket('needs', 100, 150)]);
      expect(half, 85); // 50% over → 15 points off

      final floored = computeHarmonyScore([
        _bucket('needs', 100, 500),
        _bucket('wants', 100, 500),
        _bucket('savings', 100, 500),
        _bucket('extra', 100, 500),
      ]);
      expect(floored, 0);
    });

    test('zero-planned buckets are ignored', () {
      expect(computeHarmonyScore([_bucket('needs', 0, 500)]), 100);
    });
  });

  group('HomeScreen', () {
    // The home body is a lazy ListView; give the test a tall surface so every
    // card lays out and off-screen items (buckets, alerts) are found.
    void tallSurface(WidgetTester tester) {
      tester.view.physicalSize = const Size(1200, 6000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    }

    testWidgets('renders the total income headline', (tester) async {
      tallSurface(tester);
      await pumpScreen(tester, const HomeScreen());
      expect(find.textContaining('5.420,00'), findsOneWidget);
    });

    testWidgets('renders bucket cards with fixture values', (tester) async {
      tallSurface(tester);
      await pumpScreen(tester, const HomeScreen());
      // needs actual 1.523 € of 2.005 €, savings planned 850 €.
      expect(find.textContaining('1.523'), findsOneWidget);
      expect(find.textContaining('2.005'), findsOneWidget);
      expect(find.textContaining('850'), findsWidgets);
      expect(find.text('50% TARGET'), findsOneWidget);
      expect(find.text('30% TARGET'), findsOneWidget);
      expect(find.text('20% TARGET'), findsOneWidget);
    });

    testWidgets('lists the surprise expense in recent alerts', (tester) async {
      tallSurface(tester);
      await pumpScreen(tester, const HomeScreen());
      expect(find.text('Beanie Vet Emergency'), findsOneWidget);
    });
  });
}
