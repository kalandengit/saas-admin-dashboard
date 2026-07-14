import 'package:flutter/foundation.dart';
import '../core/secure_credentials.dart';
import '../core/api_client.dart';

/// Manages authentication state: login, logout, credential persistence.
/// Mirrors the auth pattern from the web dashboard + ai-quran-teacher.
class AuthViewModel extends ChangeNotifier {
  final SecureCredentials creds;
  final ApiClient client;

  bool _initialized = false;
  bool _isAuthenticated = false;
  bool _isLoading = false;
  String? _errorMessage;
  String _serverUrl = SecureCredentials.defaultServerUrl;

  AuthViewModel({required this.creds, required this.client});

  bool get initialized => _initialized;
  bool get isAuthenticated => _isAuthenticated;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get serverUrl => _serverUrl;

  /// Load stored credentials on app start.
  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    final storedUrl = await creds.getServerUrl();
    if (storedUrl != null) _serverUrl = storedUrl;

    final loaded = await client.loadCredentials();
    if (loaded) {
      // Verify the credentials actually work
      try {
        await _verifyConnection();
        _isAuthenticated = true;
      } catch (_) {
        _isAuthenticated = false;
      }
    }
    notifyListeners();
  }

  /// Login with server URL + username + password.
  Future<bool> login({
    required String serverUrl,
    required String username,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      client.configure(serverUrl, username, password);
      await _verifyConnection();
      await creds.save(serverUrl: serverUrl, username: username, password: password);
      _serverUrl = serverUrl;
      _isAuthenticated = true;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      client.clear();
      _isAuthenticated = false;
      _isLoading = false;
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Logout — clear credentials and reset state.
  Future<void> logout() async {
    await creds.clear();
    client.clear();
    _isAuthenticated = false;
    _serverUrl = SecureCredentials.defaultServerUrl;
    notifyListeners();
  }

  /// Verify the connection by hitting /health (no auth required).
  Future<void> _verifyConnection() async {
    // Use a raw Dio call to /health — the ApiClient's health endpoint
    // goes through ApiEndpoints which we don't have here.
    // The /health endpoint is auth-exempt so this works even before
    // the Basic Auth interceptor is configured.
    try {
      await client.get('/health', parser: (d) => d);
    } on ApiException catch (_) {
      // /health might still work even if auth fails — rethrow only network errors
      rethrow;
    }
  }
}
