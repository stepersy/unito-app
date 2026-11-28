import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'api_client.dart';

/// Auth Repository - Handles secure credential storage and /app/init bootstrap
class AuthRepository {
  final FlutterSecureStorage _secureStorage;
  final ApiClient _apiClient;

  AuthRepository(this._secureStorage, this._apiClient);

  /// Store username and password securely
  Future<void> storeCredentials({
    required String username,
    required String password,
  }) async {
    await _secureStorage.write(key: 'username', value: username);
    await _secureStorage.write(key: 'password', value: password);
  }

  /// Retrieve stored username
  Future<String?> get username async =>
      await _secureStorage.read(key: 'username');

  /// Retrieve stored password
  Future<String?> get password async =>
      await _secureStorage.read(key: 'password');

  /// Clear stored credentials (logout)
  Future<void> logout() async {
    await _secureStorage.deleteAll();
    // Also clear the app init session data
    await _apiClient.logout();
  }

  /// Fetch /app/init to extract careerId and matId
  Future<Map<String, String>> initSession({
    required String username,
    required String password,
  }) async {
    // First store credentials
    await storeCredentials(
      username: username,
      password: password,
    );

    // Build the /app/init request
    // os=android, os_version will be determined at runtime, app_version from spec
    final initResponse = await _apiClient.dio.get(
      '/app/init',
      options: Options(
        headers: {
          'ResultLang': 'it',
          'X-User-Profile': '', // Will be set if multi-profile
        },
      ),
    );

    final responseData = initResponse.data;

    // Extract careerId and matId from the response
    // Critical distinction:
    // - career.id -> careerId (Career ID / stuId, e.g., 1659664)
    // - career.registrationId -> matId (Registration ID, e.g., 1585082)
    // - career.registration_number -> Visible student matricola number (e.g., "1155213")
    final careers = (responseData['careers'] as List?)
        ?.map((c) => c as Map<String, dynamic>)
        .toList();

    String? careerId;
    String? matId;
    String? registrationNumber;

    if (careers != null && careers.isNotEmpty) {
      // If multiple careers, select the active one
      final activeCareer = careers.firstWhere(
        (c) =>
            !c['is_blocked'] as bool? ?? true &&
                c['date_end'] == null,
        orElse: () => careers.first,
      );

      careerId = (activeCareer['id'] as num?).toString();
      matId = (activeCareer['registrationId'] as num?).toString();
      registrationNumber =
          activeCareer['registration_number'] as String?;
    }

    // Store matId and careerId for later use
    if (matId != null) {
      await _secureStorage.write(key: 'matId', value: matId);
    }
    if (careerId != null) {
      await _secureStorage.write(key: 'careerId', value: careerId);
    }
    if (registrationNumber != null) {
      await _secureStorage.write(key: 'profileId', value: registrationNumber);
    }

    return {
      'careerId': careerId ?? '',
      'matId': matId ?? '',
    };
  }

  /// Get the stored matId (Registration ID)
  Future<String?> get matId async =>
      await _secureStorage.read(key: 'matId');

  /// Get the stored careerId
  Future<String?> get careerId async =>
      await _secureStorage.read(key: 'careerId');

  /// Get the stored profileId (registration number)
  Future<String?> get profileId async =>
      await _secureStorage.read(key: 'profileId');
}