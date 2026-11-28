/// Exams Board Repository (Bacheca Esiti)

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../../core/api/api_models.dart';
import '../../core/storage/local_cache_service.dart';

class ExamsBoardRepository {
  final ApiClient _apiClient;
  final LocalCacheService _cache;

  ExamsBoardRepository(this._apiClient, this._cache);

  static const _cacheKeyBoard = 'exams_board';

  /// Get exams board with Stale-While-Revalidate pattern
  Future<ExamsBoardResponse> getExamsBoard({
    required String matId,
  }) async {
    final cached = _cache.get(_cacheKeyBoard);
    if (cached != null) {
      _refreshExamsBoard(matId);
      return ExamsBoardResponse.fromJson(cached);
    }

    return await _fetchExamsBoard(matId);
  }

  Future<ExamsBoardResponse> _fetchExamsBoard(String matId) async {
    try {
      final response = await _apiClient.dio.get(
        InitEndpoint.examsBoard(matId: matId),
      );

      final data = response.data as List<dynamic>;
      final wrappedData = {'exams': data};
      await _cache.save(_cacheKeyBoard, wrappedData);

      return ExamsBoardResponse.fromJson(wrappedData);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> _refreshExamsBoard(String matId) async {
    try {
      await _fetchExamsBoard(matId);
    } catch (e) {
      // Silently fail
    }
  }

  Future<ExamsBoardResponse> refreshExamsBoard({
    required String matId,
  }) async {
    await _cache.remove(_cacheKeyBoard);
    return await _fetchExamsBoard(matId);
  }

  /// Accept grade (presa visione / accettazione)
  Future<void> acceptGrade({
    required String matId,
    required String applistaId,
  }) async {
    // Note: This endpoint might vary depending on specific Cineca implementation
    // Usually it's a POST to a specific action endpoint
    await _apiClient.dio.post(
      '/auth/api/esiti/$matId/$applistaId/accetta',
    );
    await refreshExamsBoard(matId: matId);
  }

  /// Reject grade
  Future<void> rejectGrade({
    required String matId,
    required String applistaId,
  }) async {
    await _apiClient.dio.post(
      '/auth/api/esiti/$matId/$applistaId/rifiuta',
    );
    await refreshExamsBoard(matId: matId);
  }
}