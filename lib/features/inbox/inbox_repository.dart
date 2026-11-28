/// Inbox Repository (Messaggi)

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../../core/api/api_models.dart';
import '../../core/storage/local_cache_service.dart';

class InboxRepository {
  final ApiClient _apiClient;
  final LocalCacheService _cache;

  InboxRepository(this._apiClient, this._cache);

  static const _cacheKeyInbox = 'inbox';

  /// Get inbox messages with Stale-While-Revalidate pattern
  Future<InboxResponse> getInbox() async {
    final cached = _cache.get(_cacheKeyInbox);
    if (cached != null) {
      _refreshInbox();
      return InboxResponse.fromJson(cached);
    }

    return await _fetchInbox();
  }

  Future<InboxResponse> _fetchInbox() async {
    try {
      final response = await _apiClient.dio.get(
        InitEndpoint.inbox(),
      );

      final data = response.data as List<dynamic>;
      final wrappedData = {'messages': data};
      await _cache.save(_cacheKeyInbox, wrappedData);

      return InboxResponse.fromJson(wrappedData);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> _refreshInbox() async {
    try {
      await _fetchInbox();
    } catch (e) {
      // Silently fail
    }
  }

  Future<InboxResponse> refreshInbox() async {
    await _cache.remove(_cacheKeyInbox);
    return await _fetchInbox();
  }

  /// Get message detail
  Future<InboxMessage> getMessageDetail(String messageId) async {
    try {
      final response = await _apiClient.dio.get(
        InitEndpoint.inboxDetail(messageId: messageId),
      );
      return InboxMessage.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      rethrow;
    }
  }
}