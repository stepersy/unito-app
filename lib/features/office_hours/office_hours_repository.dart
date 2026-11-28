/// Professor Office Hours Repository (Ricevimento Docenti)

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../../core/api/api_models.dart';
import '../../core/storage/local_cache_service.dart';

class OfficeHoursRepository {
  final ApiClient _apiClient;
  final LocalCacheService _cache;

  OfficeHoursRepository(this._apiClient, this._cache);

  static const _cacheKeyOfficeHours = 'office_hours';

  /// Get office hours with Stale-While-Revalidate pattern
  Future<OfficeHoursResponse> getOfficeHours() async {
    final cached = _cache.get(_cacheKeyOfficeHours);
    if (cached != null) {
      _refreshOfficeHours();
      return OfficeHoursResponse.fromJson(cached);
    }

    return await _fetchOfficeHours();
  }

  Future<OfficeHoursResponse> _fetchOfficeHours() async {
    try {
      final response = await _apiClient.dio.get(
        InitEndpoint.professorOfficeHours(),
      );

      final data = response.data as List<dynamic>;
      final wrappedData = {'slots': data};
      await _cache.save(_cacheKeyOfficeHours, wrappedData);

      return OfficeHoursResponse.fromJson(wrappedData);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> _refreshOfficeHours() async {
    try {
      await _fetchOfficeHours();
    } catch (e) {
      // Silently fail
    }
  }

  Future<OfficeHoursResponse> refreshOfficeHours() async {
    await _cache.remove(_cacheKeyOfficeHours);
    return await _fetchOfficeHours();
  }
}