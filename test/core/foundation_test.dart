import 'package:finance_planner_mobile/core/format.dart';
import 'package:finance_planner_mobile/core/months.dart';
import 'package:finance_planner_mobile/widgets/common.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../helpers/fixtures.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('de_DE');
  });

  group('months', () {
    test('validation', () {
      expect(isValidMonth('2026-07'), isTrue);
      expect(isValidMonth('2026-13'), isFalse);
      expect(isValidMonth('2026-7'), isFalse);
      expect(isValidMonth('garbage'), isFalse);
    });

    test('addMonths crosses year boundaries both ways', () {
      expect(addMonths('2026-12', 1), '2027-01');
      expect(addMonths('2026-01', -1), '2025-12');
      expect(addMonths('2026-07', -19), '2024-12');
      expect(addMonths('2026-07', 0), '2026-07');
    });

    test('monthDiff', () {
      expect(monthDiff('2026-07', '2026-09'), 2);
      expect(monthDiff('2026-09', '2026-07'), -2);
      expect(monthDiff('2025-12', '2026-01'), 1);
    });

    test('labels', () {
      expect(monthLabel('2026-07'), 'July 2026');
      expect(shortMonthName('2026-01'), 'Jan');
    });
  });

  group('euro formatting', () {
    // intl separates the amount and symbol with a non-breaking space
    const nbsp = ' ';
    test('de-DE style', () {
      expect(euro(5420), '5.420,00$nbsp€');
      expect(euro(0.5), '0,50$nbsp€');
      expect(euro(1234.56, decimals: 0), '1.235$nbsp€');
      expect(euro(42, sign: true), '+42,00$nbsp€');
      expect(euro(-42, sign: true), '-42,00$nbsp€');
    });
  });

  group('parseAmount', () {
    test('accepts comma and dot decimals', () {
      expect(parseAmount('12,50'), 12.50);
      expect(parseAmount('12.50'), 12.50);
      expect(parseAmount(' 7 '), 7);
    });
    test('rejects junk', () {
      expect(parseAmount(''), isNull);
      expect(parseAmount('abc'), isNull);
      expect(parseAmount('-5'), isNull);
    });
  });

  group('fixture models', () {
    test('bundle parses and computes lookups', () {
      final b = fixtureBundle();
      expect(b.totalIncome, 5420);
      expect(b.settings.isHousehold, isTrue);
      expect(b.settings.personName(2), 'Chappy');
      expect(b.settings.ownerLabel('joint'), 'Joint');
      expect(b.bucket('needs').planned, 2005.08);
      expect(b.category(18)!.instalmentItems.single.amount, 300.0);
      expect(b.tentative.single.name, 'Concert Tickets');
      expect(b.instalments.single.paidCount, 1);
    });

    test('surprise preview parses', () {
      final p = fixtureSurprisePreview();
      expect(p.suggestions.length, 2);
      expect(p.suggestions.first.categoryName, 'Emergency Buffer');
    });
  });
}
