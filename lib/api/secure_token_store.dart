import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';

/// Session token in the platform keychain (iOS Keychain / Android Keystore),
/// server URL in plain preferences (it isn't a secret).
class SecureTokenStore implements TokenStore {
  static const _tokenKey = 'fp_session_token';
  static const _urlKey = 'fp_server_url';
  final FlutterSecureStorage _secure = const FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  @override
  Future<String?> readToken() => _secure.read(key: _tokenKey);

  @override
  Future<void> writeToken(String? token) => token == null
      ? _secure.delete(key: _tokenKey)
      : _secure.write(key: _tokenKey, value: token);

  @override
  Future<String?> readServerUrl() async =>
      (await SharedPreferences.getInstance()).getString(_urlKey);

  @override
  Future<void> writeServerUrl(String url) async {
    await (await SharedPreferences.getInstance()).setString(_urlKey, url);
  }
}
