import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../api/api_client.dart';
import 'auth_repository.dart';

/// Auth State for better management
class AuthState {
  final bool isAuthenticated;
  final bool isLoading;
  final String? error;

  AuthState({
    required this.isAuthenticated,
    this.isLoading = false,
    this.error,
  });

  factory AuthState.unauthenticated() => AuthState(isAuthenticated: false);
  factory AuthState.loading() => AuthState(isAuthenticated: false, isLoading: true);
  factory AuthState.authenticated() => AuthState(isAuthenticated: true);
  factory AuthState.error(String message) =>
      AuthState(isAuthenticated: false, error: message);
}

/// Auth Provider - Riverpod state for authentication status
class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repository;

  AuthNotifier(this._repository) : super(AuthState.unauthenticated()) {
    _checkInitialAuth();
  }

  Future<void> _checkInitialAuth() async {
    final matId = await _repository.matId;
    final careerId = await _repository.careerId;
    if (matId != null && careerId != null) {
      state = AuthState.authenticated();
    }
  }

  /// Handle deep link redirect unito-prod://...?username=...&password=...
  Future<void> handleDeepLink(Uri uri) async {
    if (uri.scheme == 'unito-prod') {
      final username = uri.queryParameters['username'];
      final password = uri.queryParameters['password'];

      if (username != null && password != null) {
        state = AuthState.loading();
        try {
          await loginWithDirectCredentials(
            username: username,
            password: password,
          );
        } catch (e) {
          state = AuthState.error(e.toString());
        }
      }
    }
  }

  /// Login with direct session credentials (fallback/power user)
  Future<void> loginWithDirectCredentials({
    required String username,
    required String password,
  }) async {
    state = AuthState.loading();
    try {
      await _repository.initSession(
        username: username,
        password: password,
      );
      state = AuthState.authenticated();
    } catch (e) {
      state = AuthState.error(e.toString());
      rethrow;
    }
  }

  /// Logout and clear state
  Future<void> logout() async {
    await _repository.logout();
    state = AuthState.unauthenticated();
  }
}

/// Auth State notifier provider
final authProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final repository = ref.read(authRepositoryProvider);
  return AuthNotifier(repository);
});

/// Auth repository provider
final authRepositoryProvider =
    Provider<AuthRepository>((ref) {
  final secureStorage = const FlutterSecureStorage();
  final apiClient = ApiClient(secureStorage);
  return AuthRepository(secureStorage, apiClient);
});