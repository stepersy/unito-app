import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'api_endpoints.dart';

/// Custom interceptor to inject Authorization: Basic (UTF-8) header
/// and handle 401 Unauthorized -> redirect to login
class AuthInterceptor extends Interceptor {
  final FlutterSecureStorage _secureStorage;
  final Dio _dio;

  AuthInterceptor(this._dio, this._secureStorage);

  @override
  void onRequest(
    Options options,
    RequestInterceptorHandler handler,
  ) async {
    // Retrieve stored credentials
    final username = await _secureStorage.read(key: 'username');
    final password = await _secureStorage.read(key: 'password');

    if (username != null && password != null) {
      // UTF-8 Basic Auth encoding
      final credentials = '$username:$password';
      final base64Credentials =
          base64Encode(utf8.encode(credentials));
      options.headers['Authorization'] =
          'Basic $base64Credentials';
    }

    // Add ResultLang header (default to Italian)
    options.headers['ResultLang'] = 'it';

    // Add X-User-Profile header if available
    final profileId = await _secureStorage.read(key: 'profileId');
    if (profileId != null) {
      options.headers['X-User-Profile'] = profileId;
    }

    // Continue request
    handler.next(options);
  }

  @override
  void onError(DioException err, RequestInterceptorHandler handler) {
    // Centralized 401 handling - redirect to login
    if (err.response?.statusCode == 401) {
      // Trigger auth cleanup and redirect to login screen
      // This will be handled by the repository layer
      // print('AuthInterceptor: 401 Unauthorized - triggering re-login');
    }
    handler.next(err);
  }
}

/// Dio configuration with base auth support
class ApiClient {
  final Dio _dio;
  final FlutterSecureStorage _secureStorage;

  ApiClient(this._secureStorage)
      : _dio = Dio(BaseOptions(
          baseUrl: 'https://unito.app.cineca.it',
          connectTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 30),
          headers: {
            'Content-Type': 'application/json',
          },
        )) {

    // Add the auth interceptor
    _dio.interceptors.add(AuthInterceptor(_dio, _secureStorage));
  }

  /// Get wrapper for making requests
  Dio get dio => _dio;

  /// Clear stored credentials (logout)
  Future<void> logout() async {
    await _secureStorage.deleteAll();
  }
}