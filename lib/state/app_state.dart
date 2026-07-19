import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../core/months.dart';
import '../models/models.dart';

enum AuthStatus { unknown, loggedOut, loggedIn }

/// Central app state: auth + the currently viewed month's bundle.
/// Mirrors the web app's MonthContext semantics (refresh after mutations,
/// out-of-order response protection when switching months quickly).
class AppState extends ChangeNotifier {
  final ApiClient api;

  AppState({required this.api}) : _month = currentMonth() {
    api.onUnauthorized = () {
      if (auth == AuthStatus.loggedIn) {
        auth = AuthStatus.loggedOut;
        bundle = null;
        notifyListeners();
      }
    };
  }

  AuthStatus auth = AuthStatus.unknown;
  String _month;
  MonthBundle? bundle;
  bool loading = false;
  String? error;
  int _requestSeq = 0;

  String get month => _month;
  Settings? get settings => bundle?.settings;

  Future<void> bootstrap() async {
    await api.init();
    if (!api.hasSession) {
      auth = AuthStatus.loggedOut;
      notifyListeners();
      return;
    }
    auth = AuthStatus.loggedIn;
    notifyListeners();
    await refresh();
    // a stale/expired token surfaces as a 401 on first load
    if (error != null && bundle == null && !api.hasSession) {
      auth = AuthStatus.loggedOut;
      notifyListeners();
    }
  }

  Future<void> login(String email, String password) async {
    await api.login(email, password);
    auth = AuthStatus.loggedIn;
    notifyListeners();
    await refresh();
  }

  Future<void> logout() async {
    await api.logout();
    auth = AuthStatus.loggedOut;
    bundle = null;
    notifyListeners();
  }

  void setMonth(String m) {
    if (!isValidMonth(m) || m == _month) return;
    _month = m;
    refresh();
  }

  Future<void> refresh() async {
    final seq = ++_requestSeq;
    loading = true;
    notifyListeners();
    try {
      final b = await api.monthBundle(_month);
      if (seq != _requestSeq) return; // superseded by a newer request
      bundle = b;
      error = null;
    } on ApiException catch (e) {
      if (seq != _requestSeq) return;
      if (e.statusCode == 401) {
        api.clearSession();
        auth = AuthStatus.loggedOut;
        bundle = null;
      }
      error = e.message;
    } catch (e) {
      if (seq != _requestSeq) return;
      error = 'Could not reach the server';
    } finally {
      if (seq == _requestSeq) {
        loading = false;
        notifyListeners();
      }
    }
  }
}
