/// Study Plan Repository (Piano di Studi)

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../../core/api/api_models.dart';
import '../../core/storage/local_cache_service.dart';

class StudyPlanRepository {
  final ApiClient _apiClient;
  final LocalCacheService _cache;

  StudyPlanRepository(this._apiClient, this._cache);

  static const _cacheKeyStudyPlans = 'study_plans';

  /// Get study plans with Stale-While-Revalidate pattern
  Future<StudyPlansResponse> getStudyPlans({
    required String careerId,
  }) async {
    final cached = _cache.get(_cacheKeyStudyPlans);
    if (cached != null) {
      _refreshStudyPlans(careerId);
      return StudyPlansResponse.fromJson(cached);
    }

    return await _fetchStudyPlans(careerId);
  }

  Future<StudyPlansResponse> _fetchStudyPlans(String careerId) async {
    try {
      final response = await _apiClient.dio.get(
        InitEndpoint.studyPlans(careerId: careerId),
      );

      final data = response.data as List<dynamic>;
      final wrappedData = {'plans': data};
      await _cache.save(_cacheKeyStudyPlans, wrappedData);

      return StudyPlansResponse.fromJson(wrappedData);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> _refreshStudyPlans(String careerId) async {
    try {
      await _fetchStudyPlans(careerId);
    } catch (e) {
      // Silently fail
    }
  }

  Future<StudyPlansResponse> refreshStudyPlans({
    required String careerId,
  }) async {
    await _cache.remove(_cacheKeyStudyPlans);
    return await _fetchStudyPlans(careerId);
  }
}