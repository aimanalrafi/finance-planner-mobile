@Tags(['golden'])
library;

import 'dart:io';

import 'package:finance_planner_mobile/screens/home_screen.dart';
import 'package:finance_planner_mobile/screens/login_screen.dart';
import 'package:finance_planner_mobile/screens/onboarding_screen.dart';
import 'package:finance_planner_mobile/screens/planning_screen.dart';
import 'package:finance_planner_mobile/screens/review_screen.dart';
import 'package:finance_planner_mobile/screens/settings_screen.dart';
import 'package:finance_planner_mobile/shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/harness.dart';

/// Renders each screen at iPhone-13 logical size with the real bundled fonts
/// and records golden PNGs for visual inspection. Regenerate with:
///   flutter test test/goldens --tags golden --update-goldens
void main() {
  setUpAll(() async {
    // Material icon glyphs (renders real icons instead of placeholder boxes)
    final flutterRoot = Platform.environment['FLUTTER_ROOT'] ??
        '${Platform.environment['HOME']}/.local/flutter';
    final iconFont = File(
        '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (iconFont.existsSync()) {
      final loader = FontLoader('MaterialIcons')
        ..addFont(Future.value(iconFont.readAsBytesSync().buffer.asByteData()));
      await loader.load();
    }
    for (final family in ['HankenGrotesk', 'JetBrainsMono']) {
      final loader = FontLoader(family);
      for (final f in Directory('assets/fonts')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.contains(family))) {
        loader.addFont(
          Future.value(f.readAsBytesSync().buffer.asByteData()),
        );
      }
      await loader.load();
    }
  });

  Future<void> shoot(WidgetTester tester, Widget screen, String name,
      {double height = 2200}) async {
    tester.view.physicalSize = Size(390 * 3, height * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await pumpScreen(tester, screen);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('rendered/$name.png'),
    );
  }

  testWidgets('home', (t) => shoot(t, const HomeScreen(), 'home'));
  testWidgets('planning',
      (t) => shoot(t, const PlanningScreen(), 'planning', height: 3600));
  testWidgets('review', (t) => shoot(t, const ReviewScreen(), 'review'));
  testWidgets('settings',
      (t) => shoot(t, const SettingsScreen(), 'settings'));
  testWidgets('onboarding',
      (t) => shoot(t, const OnboardingScreen(), 'onboarding', height: 844));
  testWidgets('login', (t) => shoot(t, const LoginScreen(), 'login', height: 844));
  testWidgets('shell with tabs', (t) => shoot(t, const TabShell(), 'shell'));
}
