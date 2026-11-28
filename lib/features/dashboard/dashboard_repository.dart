/// Dashboard Repository with offline-first caching (Stale-While-Revalidate)

import 'package:dio/dio.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../../core/api/api_models.dart';
import '../../core/storage/local_cache_service.dart';

class DashboardRepository {
  final ApiClient _apiClient;
  final LocalCacheService _cache;

  DashboardRepository(this._apiClient, this._cache);

  static const _cacheKeyDashboard = 'dashboard';
  static const _cacheKeyStats = 'stats';

  /// Get dashboard data with Stale-While-Revalidate pattern
  /// Returns cached data immediately, then updates with fresh data
  Future<DashboardResponse> getDashboard({
    required String careerId,
    required String matId,
  }) async {
    // 1. Try to return cached data immediately (instant startup)
    final cached = _cache.get(_cacheKeyDashboard);
    if (cached != null) {
      // Fire-and-forget background refresh
      _refreshDashboard(careerId, matId);
      return DashboardResponse.fromJson(cached);
    }

    // 2. No cache - fetch fresh (with loading)
    return await _fetchDashboard(careerId, matId);
  }

  /// Fetch fresh dashboard data from API
  Future<DashboardResponse> _fetchDashboard(String careerId, String matId) async {
    try {
      // Parallel requests for dashboard and stats
      final results = await Future.wait([
        _apiClient.dio.get(
          InitEndpoint.dashboard(careerId: careerId, matId: matId),
        ),
        _apiClient.dio.get(
          InitEndpoint.stats(careerId: careerId, matId: matId),
        ),
      ]);

      final dashboardData = results[0].data as Map<String, dynamic>;
      final statsData = results[1].data as Map<String, dynamic>;

      // Merge stats into dashboard
      dashboardData['career'] = {
        ...dashboardData['career'] as Map<String, dynamic>? ?? {},
        ...statsData,
      };

      // Cache the merged response
      await _cache.save(_cacheKeyDashboard, dashboardData);

      return DashboardResponse.fromJson(dashboardData);
    } catch (e) {
      rethrow;
    }
  }

  /// Background refresh - updates cache silently
  Future<void> _refreshDashboard(String careerId, String matId) async {
    try {
      final fresh = await _fetchDashboard(careerId, matId);
      // Cache updated in _fetchDashboard
    } catch (e) {
      // Silently fail background refresh
    }
  }

  /// Force refresh (pull-to-refresh)
  Future<DashboardResponse> refreshDashboard({
    required String careerId,
    required String matId,
  }) async {
    // Clear cache and fetch fresh
    await _cache.remove(_cacheKeyDashboard);
    return await _fetchDashboard(careerId, matId);
  }

  /// Check if valid cache exists
  bool hasCachedDashboard() => _cache.hasValidCache(_cacheKeyDashboard);
}