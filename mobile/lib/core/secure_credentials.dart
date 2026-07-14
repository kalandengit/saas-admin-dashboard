import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stores server URL + username + password in the platform secure storage
/// (Keychain on iOS, EncryptedSharedPreferences on Android).
///
/// Mirrors the ai-quran-teacher pattern of keeping credentials out of
/// plaintext preferences.
class SecureCredentials {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  static const _keyServerUrl = 'server_url';
  static const _keyUsername = 'username';
  static const _keyPassword = 'password';

  /// Default server URL — the VPS dashboard endpoint.
  static const defaultServerUrl = 'http://172.236.240.38:30000';

  Future<String?> getServerUrl() => _storage.read(key: _keyServerUrl);
  Future<String?> getUsername() => _storage.read(key: _keyUsername);
  Future<String?> getPassword() => _storage.read(key: _keyPassword);

  Future<void> save({
    required String serverUrl,
    required String username,
    required String password,
  }) async {
    await _storage.write(key: _keyServerUrl, value: serverUrl);
    await _storage.write(key: _keyUsername, value: username);
    await _storage.write(key: _keyPassword, value: password);
  }

  Future<void> clear() async {
    await _storage.delete(key: _keyServerUrl);
    await _storage.delete(key: _keyUsername);
    await _storage.delete(key: _keyPassword);
  }
}
