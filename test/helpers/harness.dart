import 'package:finance_planner_mobile/api/api_client.dart';
import 'package:finance_planner_mobile/core/theme.dart';
import 'package:finance_planner_mobile/models/models.dart';
import 'package:finance_planner_mobile/state/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'fixtures.dart';

/// ApiClient double: every mutation is recorded; reads serve the fixture.
/// Override behaviors per-test by setting the callbacks.
class FakeApi extends ApiClient {
  FakeApi() : super(store: InMemoryTokenStore(), baseUrl: 'http://fake');

  final List<String> calls = [];
  MonthBundle Function(String month)? onMonthBundle;
  SurprisePreview Function()? onSurprisePreview;
  List<Recurring> recurringItems = [];
  List<UnspentItem> unspentItems = [];
  List<YearMonthSummary> Function(int year)? onYearSummary;
  bool throwOnMutation = false;

  void _record(String call) {
    calls.add(call);
    if (throwOnMutation) throw ApiException(400, 'Test failure');
  }

  @override
  bool get hasSession => true;

  @override
  Future<MonthBundle> monthBundle(String month) async =>
      (onMonthBundle ?? (m) => fixtureBundle(month: m))(month);

  @override
  Future<Settings> getSettings() async => fixtureBundle().settings;

  @override
  Future<Settings> updateSettings(Map<String, dynamic> patch) async {
    _record('updateSettings:$patch');
    return fixtureBundle().settings;
  }

  @override
  Future<void> addIncome(
      String month, int personId, String name, double amount) async {
    _record('addIncome:$month:$personId:$name:$amount');
  }

  @override
  Future<void> updateIncome(int id, {String? name, double? amount}) async {
    _record('updateIncome:$id:$name:$amount');
  }

  @override
  Future<void> deleteIncome(int id) async => _record('deleteIncome:$id');

  @override
  Future<List<Category>> categories({bool includeArchived = false}) async =>
      fixtureBundle().categories;

  @override
  Future<void> addCategory(Map<String, dynamic> body) async =>
      _record('addCategory:$body');

  @override
  Future<void> updateCategory(int id, Map<String, dynamic> patch) async =>
      _record('updateCategory:$id:$patch');

  @override
  Future<Map<String, dynamic>> deleteCategory(int id) async {
    _record('deleteCategory:$id');
    return {'ok': true, 'archived': true};
  }

  @override
  Future<void> setPlans(String month, Map<int, double> planned) async =>
      _record('setPlans:$month:$planned');

  @override
  Future<void> copyPlan(String from, String to) async =>
      _record('copyPlan:$from:$to');

  @override
  Future<void> addExpense(Map<String, dynamic> body) async =>
      _record('addExpense:$body');

  @override
  Future<void> updateExpense(int id, Map<String, dynamic> patch) async =>
      _record('updateExpense:$id:$patch');

  @override
  Future<void> deleteExpense(int id) async => _record('deleteExpense:$id');

  @override
  Future<void> addInstalment(Map<String, dynamic> body) async =>
      _record('addInstalment:$body');

  @override
  Future<void> updateInstalment(int id, Map<String, dynamic> patch) async =>
      _record('updateInstalment:$id:$patch');

  @override
  Future<void> deleteInstalment(int id) async => _record('deleteInstalment:$id');

  @override
  Future<List<Recurring>> recurring() async => recurringItems;

  @override
  Future<void> addRecurring(Map<String, dynamic> body) async =>
      _record('addRecurring:$body');

  @override
  Future<void> updateRecurring(int id, Map<String, dynamic> patch) async =>
      _record('updateRecurring:$id:$patch');

  @override
  Future<void> deleteRecurring(int id) async => _record('deleteRecurring:$id');

  @override
  Future<SurprisePreview> surprisePreview(
      String month, int categoryId, double amount) async {
    calls.add('surprisePreview:$month:$categoryId:$amount');
    return (onSurprisePreview ?? fixtureSurprisePreview)();
  }

  @override
  Future<void> surpriseApply({
    required String month,
    required String name,
    required int categoryId,
    required double amount,
    String? ownerTag,
    String? note,
    required List<({int fromCategoryId, double amount})> moves,
  }) async {
    _record('surpriseApply:$month:$name:$categoryId:$amount:$moves');
  }

  @override
  Future<List<YearMonthSummary>> yearSummary(int year) async =>
      (onYearSummary ?? fixtureYear)(year);

  @override
  Future<({bool closed, List<UnspentItem> unspent})> closeInfo(
          String month) async =>
      (closed: false, unspent: unspentItems);

  @override
  Future<void> closeMonth(String month,
          List<({int categoryId, String action, double amount})> actions) async =>
      _record('closeMonth:$month:$actions');

  @override
  Future<void> reopenMonth(String month) async => _record('reopenMonth:$month');
}

/// Pumps [child] inside the app chrome (theme + AppState provider) and loads
/// the initial bundle.
Future<AppState> pumpScreen(
  WidgetTester tester,
  Widget child, {
  FakeApi? api,
}) async {
  final fake = api ?? FakeApi();
  final state = AppState(api: fake);
  state.auth = AuthStatus.loggedIn;
  await state.refresh();
  await tester.pumpWidget(
    ChangeNotifierProvider.value(
      value: state,
      child: MaterialApp(theme: buildTheme(), home: Scaffold(body: child)),
    ),
  );
  await tester.pumpAndSettle();
  return state;
}
