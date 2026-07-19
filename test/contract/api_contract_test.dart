@Tags(['contract'])
library;

import 'dart:io';

import 'package:finance_planner_mobile/api/api_client.dart';
import 'package:flutter_test/flutter_test.dart';

/// Live contract test: exercises ApiClient against a REAL running server
/// (the web repo's API). Skipped unless CONTRACT_BASE_URL is set, e.g.:
///
///   CONTRACT_BASE_URL=http://localhost:3780 \
///   CONTRACT_EMAIL=test@test.de CONTRACT_PASSWORD=testpass123 \
///   flutter test test/contract --tags contract
void main() {
  final baseUrl = Platform.environment['CONTRACT_BASE_URL'];
  final email = Platform.environment['CONTRACT_EMAIL'] ?? 'test@test.de';
  final password = Platform.environment['CONTRACT_PASSWORD'] ?? 'testpass123';

  if (baseUrl == null) {
    test('skipped — CONTRACT_BASE_URL not set', () {});
    return;
  }

  late ApiClient api;
  const month = '2026-07';

  setUpAll(() async {
    api = ApiClient(store: InMemoryTokenStore(), baseUrl: baseUrl);
    await api.init();
  });

  test('rejects bad credentials', () async {
    expect(
      () => api.login(email, 'definitely-wrong'),
      throwsA(isA<ApiException>()),
    );
  });

  test('logs in and stores session', () async {
    await api.login(email, password);
    expect(api.hasSession, isTrue);
  });

  test('full planning journey round-trips', () async {
    await api.updateSettings({
      'mode': 'household',
      'framework': '50/30/20',
      'onboarded': true,
      'persons': [
        {'id': 1, 'name': 'Guppy'},
        {'id': 2, 'name': 'Chappy'},
      ],
    });

    await api.addIncome(month, 1, 'Main Job', 2800);
    await api.addIncome(month, 2, 'Main Job', 2400);

    var bundle = await api.monthBundle(month);
    expect(bundle.totalIncome, 5200);
    expect(bundle.settings.isHousehold, isTrue);

    final rent = bundle.categories.firstWhere((c) => c.name == 'Rent');
    final travel = bundle.categories.firstWhere((c) => c.name == 'Travel');
    await api.setPlans(month, {rent.id: 1400, travel.id: 300});

    await api.addInstalment({
      'name': 'Contract Trip',
      'category_id': travel.id,
      'total': 900,
      'months': 3,
      'start_month': month,
    });

    bundle = await api.monthBundle(month);
    expect(bundle.category(travel.id)!.autoPlanned, 300);
    expect(bundle.instalments.single.monthly, 300);

    await api.addExpense({
      'month': month,
      'category_id': rent.id,
      'name': 'Rent payment',
      'amount': 1400,
      'owner_tag': 'joint',
    });

    final preview = await api.surprisePreview(month, rent.id, 150);
    expect(preview.amount, 150);
    expect(preview.suggestions, isNotEmpty);

    await api.surpriseApply(
      month: month,
      name: 'Contract Surprise',
      categoryId: rent.id,
      amount: 150,
      moves: [
        (
          fromCategoryId: preview.suggestions.first.categoryId,
          amount: preview.suggestions.first.take,
        ),
      ],
    );

    bundle = await api.monthBundle(month);
    expect(
      bundle.expenses.any((e) => e.name == 'Contract Surprise' && e.surprise),
      isTrue,
    );

    final year = await api.yearSummary(2026);
    expect(year, hasLength(12));
    expect(year.firstWhere((m) => m.month == month).income, 5200);

    // close-out on an empty past month
    const past = '2026-06';
    final info = await api.closeInfo(past);
    expect(info.closed, isFalse);
    await api.closeMonth(past, []);
    expect((await api.closeInfo(past)).closed, isTrue);
    await api.reopenMonth(past);
    expect((await api.closeInfo(past)).closed, isFalse);
  });

  test('logout clears session', () async {
    await api.logout();
    expect(api.hasSession, isFalse);
    expect(() => api.monthBundle(month), throwsA(isA<ApiException>()));
  });
}
