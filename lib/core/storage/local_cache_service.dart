/// Local JSON Cache Service (Stale-While-Revalidate pattern)
/// Provides instant-offline startup by rendering locally cached data
/// while syncing fresh data in the background.

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

const _cacheKeyPrefix = 'uni_to_cache_';
const _cacheTtlHours = 24; // Cache TTL in hours

/// Cache entry with timestamp for validity checking
class CacheEntry {
  final Map<String, dynamic> data;
  final DateTime timestamp;

  CacheEntry({
    required this.data,
    required this.timestamp,
  });

  bool get isValid {
    final now = DateTime.now();
    return now.difference(timestamp).inHours < _cacheTtlHours;
  }

  Map<String, dynamic> toJson() => {
        'data': data,
        'timestamp': timestamp.toIso8601String(),
      };

  factory CacheEntry.fromJson(Map<String, dynamic> json) =>
      CacheEntry(
        data: json['data'] as Map<String, dynamic>,
        timestamp: DateTime.parse(json['timestamp'] as String),
      );
}

/// Singleton cache service for instant-offline UX
class LocalCacheService {
  LocalCacheService._internal();
  static final LocalCacheService _instance =
      LocalCacheService._internal();
  factory LocalCacheService() => _instance;

  SharedPreferences? _prefs;

  /// Initialize preferences
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  /// Save cached data for a key
  Future<void> save(String key, Map<String, dynamic> data) async {
    final entry = CacheEntry(data: data, timestamp: DateTime.now());
    final json = jsonEncode(entry.toJson());
    await _prefs!.setString('$_cacheKeyPrefix$key', json);
  }

  /// Get cached data if valid, otherwise return null
  Map<String, dynamic>? get(String key) {
    final json = _prefs!.getString('$_cacheKeyPrefix$key');
    if (json == null) return null;

    final entry = CacheEntry.fromJson(jsonDecode(json) as Map<String, dynamic>);
    if (!entry.isValid) {
      // Cache expired, remove it
      _prefs!.remove('$_cacheKeyPrefix$key');
      return null;
    }

    return entry.data;
  }

  /// Check if valid cache exists for key
  bool hasValidCache(String key) {
    final json = _prefs!.getString('$_cacheKeyPrefix$key');
    if (json == null) return false;

    final entry = CacheEntry.fromJson(jsonDecode(json) as Map<String, dynamic>);
    return entry.isValid;
  }

  /// Remove cached data for a key
  Future<void> remove(String key) async {
    await _prefs!.remove('$_cacheKeyPrefix$key');
  }

  /// Clear all caches
  Future<void> clearAll() async {
    final keys = _prefs!.getKeys().where((key) =>
        key.startsWith(_cacheKeyPrefix));
    for (final key in keys) {
      await _prefs!.remove(key);
    }
  }
}