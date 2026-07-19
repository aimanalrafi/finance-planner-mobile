import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/models.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;
  ApiException(this.statusCode, this.message);
  @override
  String toString() => message;
}

/// Persists the session token + server URL. Real app uses secure storage;
/// tests inject an in-memory implementation.
abstract class TokenStore {
  Future<String?> readToken();
  Future<void> writeToken(String? token);
  Future<String?> readServerUrl();
  Future<void> writeServerUrl(String url);
}

class InMemoryTokenStore implements TokenStore {
  String? _token;
  String? _url;
  @override
  Future<String?> readToken() async => _token;
  @override
  Future<void> writeToken(String? token) async => _token = token;
  @override
  Future<String?> readServerUrl() async => _url;
  @override
  Future<void> writeServerUrl(String url) async => _url = url;
}

const String kDefaultServerUrl = 'http://46.225.129.13:8090';
const String _cookieName = 'fp_session';

/// Typed client for the finance-planner server API.
/// Manages the fp_session cookie manually (Dart's http has no cookie jar).
class ApiClient {
  final http.Client _http;
  final TokenStore store;
  String baseUrl;
  String? _token;

  ApiClient({http.Client? httpClient, required this.store, String? baseUrl})
      : _http = httpClient ?? http.Client(),
        baseUrl = baseUrl ?? kDefaultServerUrl;

  Future<void> init() async {
    _token = await store.readToken();
    final saved = await store.readServerUrl();
    if (saved != null && saved.isNotEmpty) baseUrl = saved;
  }

  bool get hasSession => _token != null;

  Future<void> setServerUrl(String url) async {
    baseUrl = url.replaceAll(RegExp(r'/+$'), '');
    await store.writeServerUrl(baseUrl);
  }

  Map<String, String> _headers({bool json = false}) => {
        if (json) 'Content-Type': 'application/json',
        if (_token != null) 'Cookie': '$_cookieName=$_token',
      };

  /// Invoked whenever the server answers 401 — lets the app return to login.
  void Function()? onUnauthorized;

  dynamic _decode(http.Response res) {
    dynamic body;
    try {
      body = res.body.isEmpty ? {} : jsonDecode(res.body);
    } catch (_) {
      // non-JSON body (proxy error page, crash HTML) — fall through to status
      body = {};
    }
    if (res.statusCode >= 200 && res.statusCode < 300) return body;
    if (res.statusCode == 401) {
      clearSession();
      onUnauthorized?.call();
    }
    final msg = body is Map && body['error'] is String
        ? body['error'] as String
        : 'Request failed (${res.statusCode})';
    throw ApiException(res.statusCode, msg);
  }

  Future<dynamic> _get(String path) async =>
      _decode(await _http.get(Uri.parse('$baseUrl$path'), headers: _headers()));

  Future<dynamic> _send(String method, String path, [Object? body]) async {
    final req = http.Request(method, Uri.parse('$baseUrl$path'));
    req.headers.addAll(_headers(json: body != null));
    if (body != null) req.body = jsonEncode(body);
    final res = await http.Response.fromStream(await _http.send(req));
    return _decode(res);
  }

  // ---- auth ----

  Future<void> login(String email, String password) async {
    final res = await _http.post(
      Uri.parse('$baseUrl/api/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );
    _decode(res);
    final setCookie = res.headers['set-cookie'] ?? '';
    final match = RegExp('$_cookieName=([^;]+)').firstMatch(setCookie);
    if (match == null) {
      throw ApiException(500, 'Login succeeded but no session cookie received');
    }
    _token = Uri.decodeComponent(match.group(1)!);
    await store.writeToken(_token);
  }

  Future<void> logout() async {
    try {
      await _send('POST', '/api/auth/logout');
    } catch (_) {/* clear local session regardless */}
    _token = null;
    await store.writeToken(null);
  }

  void clearSession() {
    _token = null;
    store.writeToken(null);
  }

  // ---- data ----

  Future<MonthBundle> monthBundle(String month) async =>
      MonthBundle.fromJson(await _get('/api/month/$month'));

  Future<Settings> getSettings() async =>
      Settings.fromJson(await _get('/api/settings'));

  Future<Settings> updateSettings(Map<String, dynamic> patch) async =>
      Settings.fromJson(await _send('PUT', '/api/settings', patch));

  Future<void> addIncome(String month, int personId, String name, double amount) =>
      _send('POST', '/api/incomes', {
        'month': month,
        'person_id': personId,
        'name': name,
        'amount': amount,
      });

  Future<void> updateIncome(int id, {String? name, double? amount}) =>
      _send('PUT', '/api/incomes/$id', {
        'name': ?name,
        'amount': ?amount,
      });

  Future<void> deleteIncome(int id) => _send('DELETE', '/api/incomes/$id');

  Future<List<Category>> categories({bool includeArchived = false}) async {
    final list = await _get('/api/categories${includeArchived ? '?archived=1' : ''}');
    return [for (final c in list as List) Category.fromJson(c)];
  }

  Future<void> addCategory(Map<String, dynamic> body) =>
      _send('POST', '/api/categories', body);

  Future<void> updateCategory(int id, Map<String, dynamic> patch) =>
      _send('PUT', '/api/categories/$id', patch);

  Future<Map<String, dynamic>> deleteCategory(int id) async =>
      Map<String, dynamic>.from(await _send('DELETE', '/api/categories/$id'));

  Future<void> setPlans(String month, Map<int, double> planned) =>
      _send('PUT', '/api/plans', {
        'month': month,
        'items': [
          for (final e in planned.entries)
            {'category_id': e.key, 'planned': e.value},
        ],
      });

  Future<void> copyPlan(String from, String to) =>
      _send('POST', '/api/plans', {'from': from, 'to': to});

  Future<void> addExpense(Map<String, dynamic> body) =>
      _send('POST', '/api/expenses', body);

  Future<void> updateExpense(int id, Map<String, dynamic> patch) =>
      _send('PUT', '/api/expenses/$id', patch);

  Future<void> deleteExpense(int id) => _send('DELETE', '/api/expenses/$id');

  Future<void> addInstalment(Map<String, dynamic> body) =>
      _send('POST', '/api/instalments', body);

  Future<void> updateInstalment(int id, Map<String, dynamic> patch) =>
      _send('PUT', '/api/instalments/$id', patch);

  Future<void> deleteInstalment(int id) => _send('DELETE', '/api/instalments/$id');

  Future<List<Recurring>> recurring() async {
    final list = await _get('/api/recurring');
    return [for (final r in list as List) Recurring.fromJson(r)];
  }

  Future<void> addRecurring(Map<String, dynamic> body) =>
      _send('POST', '/api/recurring', body);

  Future<void> updateRecurring(int id, Map<String, dynamic> patch) =>
      _send('PUT', '/api/recurring/$id', patch);

  Future<void> deleteRecurring(int id) => _send('DELETE', '/api/recurring/$id');

  Future<SurprisePreview> surprisePreview(
          String month, int categoryId, double amount) async =>
      SurprisePreview.fromJson(await _send('POST', '/api/surprise', {
        'month': month,
        'category_id': categoryId,
        'amount': amount,
      }));

  Future<void> surpriseApply({
    required String month,
    required String name,
    required int categoryId,
    required double amount,
    String? ownerTag,
    String? note,
    required List<({int fromCategoryId, double amount})> moves,
  }) =>
      _send('POST', '/api/surprise/apply', {
        'month': month,
        'name': name,
        'category_id': categoryId,
        'amount': amount,
        'owner_tag': ?ownerTag,
        'note': ?note,
        'moves': [
          for (final m in moves)
            {'from_category_id': m.fromCategoryId, 'amount': m.amount},
        ],
      });

  Future<List<YearMonthSummary>> yearSummary(int year) async {
    final list = await _get('/api/year/$year');
    return [for (final m in list as List) YearMonthSummary.fromJson(m)];
  }

  Future<({bool closed, List<UnspentItem> unspent})> closeInfo(String month) async {
    final j = await _get('/api/month/$month/close');
    return (
      closed: j['closed'] == true,
      unspent: [
        for (final u in (j['unspent'] as List? ?? [])) UnspentItem.fromJson(u),
      ],
    );
  }

  Future<void> closeMonth(String month,
          List<({int categoryId, String action, double amount})> actions) =>
      _send('POST', '/api/month/$month/close', {
        'actions': [
          for (final a in actions)
            {
              'category_id': a.categoryId,
              'action': a.action,
              'amount': a.amount,
            },
        ],
      });

  Future<void> reopenMonth(String month) =>
      _send('DELETE', '/api/month/$month/close');
}
