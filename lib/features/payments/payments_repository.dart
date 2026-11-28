/// Payments Repository (PagoPA)

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../../core/api/api_models.dart';
import '../../core/storage/local_cache_service.dart';

class PaymentsRepository {
  final ApiClient _apiClient;
  final LocalCacheService _cache;

  PaymentsRepository(this._apiClient, this._cache);

  static const _cacheKeyPayments = 'payments';

  /// Get payments overview
  Future<PaymentsOverviewResponse> getPayments({
    required String matId,
  }) async {
    final cached = _cache.get(_cacheKeyPayments);
    if (cached != null) {
      _refreshPayments(matId);
      return PaymentsOverviewResponse.fromJson(cached);
    }

    return await _fetchPayments(matId);
  }

  Future<PaymentsOverviewResponse> _fetchPayments(String matId) async {
    try {
      final response = await _apiClient.dio.get(
        InitEndpoint.payments(matId: matId),
      );

      final data = response.data as List<dynamic>;
      final wrappedData = {'years': data};
      await _cache.save(_cacheKeyPayments, wrappedData);

      return PaymentsOverviewResponse.fromJson(wrappedData);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> _refreshPayments(String matId) async {
    try {
      await _fetchPayments(matId);
    } catch (e) {
      // Silently fail
    }
  }

  Future<PaymentsOverviewResponse> refreshPayments({
    required String matId,
  }) async {
    await _cache.remove(_cacheKeyPayments);
    return await _fetchPayments(matId);
  }
}