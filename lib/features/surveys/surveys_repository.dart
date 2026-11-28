/// Surveys Repository (Questionari)

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../../core/api/api_models.dart';
import '../../core/storage/local_cache_service.dart';

class SurveysRepository {
  final ApiClient _apiClient;
  final LocalCacheService _cache;

  SurveysRepository(this._apiClient, this._cache);

  static const _cacheKeySurveys = 'surveys';

  /// Get surveys with Stale-While-Revalidate pattern
  Future<SurveysResponse> getSurveys() async {
    final cached = _cache.get(_cacheKeySurveys);
    if (cached != null) {
      _refreshSurveys();
      return SurveysResponse.fromJson(cached);
    }

    return await _fetchSurveys();
  }

  Future<SurveysResponse> _fetchSurveys() async {
    try {
      final response = await _apiClient.dio.get(
        InitEndpoint.surveys(),
      );

      final data = response.data as List<dynamic>;
      final wrappedData = {'surveys': data};
      await _cache.save(_cacheKeySurveys, wrappedData);

      return SurveysResponse.fromJson(wrappedData);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> _refreshSurveys() async {
    try {
      await _fetchSurveys();
    } catch (e) {
      // Silently fail
    }
  }

  Future<SurveysResponse> refreshSurveys() async {
    await _cache.remove(_cacheKeySurveys);
    return await _fetchSurveys();
  }
}