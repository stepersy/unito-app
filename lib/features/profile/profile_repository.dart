/// Profile Repository (Anagrafica)

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../../core/api/api_models.dart';
import '../../core/storage/local_cache_service.dart';

class ProfileRepository {
  final ApiClient _apiClient;
  final LocalCacheService _cache;

  ProfileRepository(this._apiClient, this._cache);

  static const _cacheKeyAnagrafica = 'anagrafica';

  /// Get student profile with Stale-While-Revalidate pattern
  Future<AnagraficaResponse> getAnagrafica() async {
    final cached = _cache.get(_cacheKeyAnagrafica);
    if (cached != null) {
      _refreshAnagrafica();
      return AnagraficaResponse.fromJson(cached);
    }

    return await _fetchAnagrafica();
  }

  Future<AnagraficaResponse> _fetchAnagrafica() async {
    try {
      final response = await _apiClient.dio.get(
        InitEndpoint.anagrafica,
      );

      final data = response.data as Map<String, dynamic>;
      await _cache.save(_cacheKeyAnagrafica, data);

      return AnagraficaResponse.fromJson(data);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> _refreshAnagrafica() async {
    try {
      await _fetchAnagrafica();
    } catch (e) {
      // Silently fail
    }
  }

  Future<AnagraficaResponse> refreshAnagrafica() async {
    await _cache.remove(_cacheKeyAnagrafica);
    return await _fetchAnagrafica();
  }
}