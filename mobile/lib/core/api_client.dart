import 'dart:convert';
import 'package:dio/dio.dart';
import 'secure_credentials.dart';

/// Typed API exception with HTTP status code + message.
/// Mirrors the ai-quran-teacher APIError.badStatus pattern.
class ApiException implements Exception {
  final int? statusCode;
  final String message;

  ApiException({this.statusCode, required this.message});

  factory ApiException.fromDioError(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return ApiException(message: 'Connection timed out. Check the server URL and network.');
    }
    if (e.type == DioExceptionType.connectionError) {
      return ApiException(message: 'Cannot reach the server. Verify the URL and that the VPS is running.');
    }
    if (e.response != null) {
      final code = e.response!.statusCode ?? 0;
      // Try to extract detail from JSON error body
      String detail = e.response!.statusMessage ?? 'Request failed';
      try {
        final body = e.response!.data;
        if (body is Map && body.containsKey('detail')) {
          detail = body['detail'].toString();
        } else if (body is String) {
          detail = body;
        }
      } catch (_) {}
      if (code == 401) {
        return ApiException(statusCode: 401, message: 'Authentication failed. Check your credentials.');
      }
      if (code == 404) {
        return ApiException(statusCode: 404, message: detail);
      }
      return ApiException(statusCode: code, message: detail);
    }
    return ApiException(message: e.message ?? 'Unknown error');
  }

  @override
  String toString() => message;
}

/// Dio-based HTTP client with Basic Auth interceptor.
///
/// The client is reconfigured when credentials change (login/logout).
/// On 401, the caller is responsible for redirecting to login.
class ApiClient {
  final SecureCredentials _creds;
  late Dio _dio;

  String _serverUrl = '';
  String _username = '';
  String _password = '';
  String _basicAuthHeader = '';

  ApiClient(this._creds) {
    _dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 30),
      headers: {'Content-Type': 'application/json'},
    ));
    _setupInterceptors();
  }

  void _setupInterceptors() {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        // Add Basic Auth header to every request (except /health)
        if (!options.path.contains('/health') && _basicAuthHeader.isNotEmpty) {
          options.headers['Authorization'] = _basicAuthHeader;
        }
        handler.next(options);
      },
    ));
  }

  /// Whether credentials have been loaded.
  bool get isConfigured => _basicAuthHeader.isNotEmpty;

  String get serverUrl => _serverUrl;
  String get username => _username;

  /// Load stored credentials and configure the client.
  Future<bool> loadCredentials() async {
    final url = await _creds.getServerUrl();
    final user = await _creds.getUsername();
    final pass = await _creds.getPassword();

    if (url != null && user != null && pass != null) {
      configure(url, user, pass);
      return true;
    }
    return false;
  }

  /// Configure the client with explicit credentials (login).
  void configure(String serverUrl, String username, String password) {
    _serverUrl = serverUrl.replaceAll(RegExp(r'/+$'), ''); // strip trailing slash
    _username = username;
    _password = password;
    _basicAuthHeader = 'Basic ${base64Encode(utf8.encode('$username:$password'))}';
    _dio.options.baseUrl = _serverUrl;
  }

  /// Clear credentials (logout).
  void clear() {
    _serverUrl = '';
    _username = '';
    _password = '';
    _basicAuthHeader = '';
    _dio.options.baseUrl = '';
  }

  // --- HTTP methods ---

  Future<T> get<T>(String path, {Map<String, dynamic>? query, required T Function(dynamic) parser}) async {
    try {
      final response = await _dio.get(path, queryParameters: query);
      return parser(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<String> getText(String path, {Map<String, dynamic>? query}) async {
    try {
      final response = await _dio.get(path, queryParameters: query);
      return response.data.toString();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<T> post<T>(String path, {dynamic body, required T Function(dynamic) parser}) async {
    try {
      final response = await _dio.post(path, data: body);
      return parser(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<T> put<T>(String path, {dynamic body, required T Function(dynamic) parser}) async {
    try {
      final response = await _dio.put(path, data: body);
      return parser(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> delete(String path) async {
    try {
      await _dio.delete(path);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
