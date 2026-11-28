/// Exam Sessions Repository (Appelli)

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../../core/api/api_models.dart';
import '../../core/storage/local_cache_service.dart';

class ExamSessionsRepository {
  final ApiClient _apiClient;
  final LocalCacheService _cache;

  ExamSessionsRepository(this._apiClient, this._cache);

  static const _cacheKeySessions = 'exam_sessions';

  /// Get available exam sessions
  Future<ExamSessionsResponse> getAvailableSessions({
    required String careerId,
    required String matId,
  }) async {
    final cached = _cache.get(_cacheKeySessions);
    if (cached != null) {
      _refreshSessions(careerId, matId);
      return ExamSessionsResponse.fromJson(cached);
    }

    return await _fetchSessions(careerId, matId);
  }

  Future<ExamSessionsResponse> _fetchSessions(String careerId, String matId) async {
    try {
      final response = await _apiClient.dio.get(
        InitEndpoint.examSessions(careerId: careerId, matId: matId),
      );

      final data = response.data as List<dynamic>;
      final wrappedData = {'sessions': data};
      await _cache.save(_cacheKeySessions, wrappedData);

      return ExamSessionsResponse.fromJson(wrappedData);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> _refreshSessions(String careerId, String matId) async {
    try {
      await _fetchSessions(careerId, matId);
    } catch (e) {
      // Silently fail
    }
  }

  Future<ExamSessionsResponse> refreshSessions({
    required String careerId,
    required String matId,
  }) async {
    await _cache.remove(_cacheKeySessions);
    return await _fetchSessions(careerId, matId);
  }

  /// Book an exam session
  Future<void> bookSession({
    required String careerId,
    required String adsceId,
    required String cmdId,
    String? roundId,
  }) async {
    await _apiClient.dio.post(
      InitEndpoint.examBooking(
        careerId: careerId,
        adsceId: adsceId,
        cmdId: cmdId,
        roundId: roundId,
      ),
    );
    // Refresh with both IDs
    final matId = await _getStoredMatId();
    if (matId != null) {
      await refreshSessions(careerId: careerId, matId: matId);
    }
  }

  /// Cancel a booking
  Future<void> cancelBooking({
    required String careerId,
    required String adsceId,
    required String cmdId,
  }) async {
    await _apiClient.dio.delete(
      InitEndpoint.examCancellation(
        careerId: careerId,
        adsceId: adsceId,
        cmdId: cmdId,
      ),
    );
    // Refresh with both IDs
    final matId = await _getStoredMatId();
    if (matId != null) {
      await refreshSessions(careerId: careerId, matId: matId);
    }
  }

  Future<String?> _getStoredMatId() async {
    // This would ideally be passed in, but for now we just use the stored value
    // In practice, the caller should pass matId
    return null; // Placeholder - in real implementation, pass matId as parameter
  }
}