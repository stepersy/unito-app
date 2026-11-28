/// Transcript Repository with offline-first caching

import 'package:dio/dio.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../../core/api/api_models.dart';
import '../../core/storage/local_cache_service.dart';

class TranscriptRepository {
  final ApiClient _apiClient;
  final LocalCacheService _cache;

  TranscriptRepository(this._apiClient, this._cache);

  static const _cacheKeyTranscript = 'transcript';

  /// Get transcript with Stale-While-Revalidate pattern
  Future<TranscriptResponse> getTranscript({
    required String matId,
  }) async {
    // 1. Try cached data first
    final cached = _cache.get(_cacheKeyTranscript);
    if (cached != null) {
      _refreshTranscript(matId);
      return TranscriptResponse.fromJson(cached);
    }

    // 2. Fetch fresh
    return await _fetchTranscript(matId);
  }

  Future<TranscriptResponse> _fetchTranscript(String matId) async {
    try {
      final response = await _apiClient.dio.get(
        InitEndpoint.transcript(matId: matId),
      );

      final data = response.data as Map<String, dynamic>;
      await _cache.save(_cacheKeyTranscript, data);

      return TranscriptResponse.fromJson(data);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> _refreshTranscript(String matId) async {
    try {
      await _fetchTranscript(matId);
    } catch (e) {
      // Silently fail
    }
  }

  Future<TranscriptResponse> refreshTranscript({
    required String matId,
  }) async {
    await _cache.remove(_cacheKeyTranscript);
    return await _fetchTranscript(matId);
  }

  bool hasCachedTranscript() => _cache.hasValidCache(_cacheKeyTranscript);
}