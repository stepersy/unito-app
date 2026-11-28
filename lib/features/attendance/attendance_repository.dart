/// Attendance Repository (Attestati Presenza)

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../../core/api/api_models.dart';
import '../../core/storage/local_cache_service.dart';

class AttendanceRepository {
  final ApiClient _apiClient;
  final LocalCacheService _cache;

  AttendanceRepository(this._apiClient, this._cache);

  static const _cacheKeyAttendance = 'attendance_certificates';

  /// Get attendance certificates with Stale-While-Revalidate pattern
  Future<AttendanceResponse> getCertificates() async {
    final cached = _cache.get(_cacheKeyAttendance);
    if (cached != null) {
      _refreshCertificates();
      return AttendanceResponse.fromJson(cached);
    }

    return await _fetchCertificates();
  }

  Future<AttendanceResponse> _fetchCertificates() async {
    try {
      final response = await _apiClient.dio.get(
        InitEndpoint.attendanceCertificates(),
      );

      final data = response.data as List<dynamic>;
      final wrappedData = {'certificates': data};
      await _cache.save(_cacheKeyAttendance, wrappedData);

      return AttendanceResponse.fromJson(wrappedData);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> _refreshCertificates() async {
    try {
      await _fetchCertificates();
    } catch (e) {
      // Silently fail
    }
  }

  Future<AttendanceResponse> refreshCertificates() async {
    await _cache.remove(_cacheKeyAttendance);
    return await _fetchCertificates();
  }
}