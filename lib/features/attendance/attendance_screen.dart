/// Attendance Screen - Attestati di Presenza

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_models.dart';
import '../../core/storage/local_cache_service.dart';
import 'attendance_repository.dart';

/// Attendance repository provider
final attendanceRepositoryProvider = Provider<AttendanceRepository>((ref) {
  final secureStorage = const FlutterSecureStorage();
  final apiClient = ApiClient(secureStorage);
  final cache = LocalCacheService();
  return AttendanceRepository(apiClient, cache);
});

/// Attendance state notifier
class AttendanceNotifier extends StateNotifier<AsyncValue<AttendanceResponse>> {
  final AttendanceRepository _repository;

  AttendanceNotifier(this._repository) : super(const AsyncValue.loading()) {
    _loadCertificates();
  }

  Future<void> _loadCertificates() async {
    try {
      final data = await _repository.getCertificates();
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> refresh() async {
    try {
      final data = await _repository.refreshCertificates();
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final attendanceProvider = StateNotifierProvider<AttendanceNotifier, AsyncValue<AttendanceResponse>>((ref) {
  final repository = ref.read(attendanceRepositoryProvider);
  return AttendanceNotifier(repository);
});

class AttendanceScreen extends ConsumerWidget {
  const AttendanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attendanceAsync = ref.watch(attendanceProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Attestati di Presenza'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(attendanceProvider.notifier).refresh(),
          ),
        ],
      ),
      body: attendanceAsync.when(
        data: (response) => _buildCertificatesList(context, theme, response.certificates, ref),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Errore: $e')),
      ),
    );
  }

  Widget _buildCertificatesList(BuildContext context, ThemeData theme, List<AttendanceCertificate> certificates, WidgetRef ref) {
    if (certificates.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.assignment_outlined, size: 64, color: theme.colorScheme.outline),
            const SizedBox(height: 16),
            Text(
              'Nessun attestato disponibile',
              style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.outline),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(attendanceProvider.notifier).refresh(),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: certificates.length,
        itemBuilder: (context, index) {
          final certificate = certificates[index];
          return _CertificateItem(certificate: certificate);
        },
      ),
    );
  }
}

class _CertificateItem extends StatelessWidget {
  final AttendanceCertificate certificate;

  const _CertificateItem({required this.certificate});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: theme.colorScheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        title: Text(
          certificate.examName,
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              'Sostenuto il ${DateFormat('dd/MM/yyyy').format(certificate.date)}',
              style: theme.textTheme.bodySmall,
            ),
            Text(
              'Docente: ${certificate.professor}',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.download),
          onPressed: () => _launchPdfUrl(certificate.pdfUrl),
        ),
        onTap: () => _launchPdfUrl(certificate.pdfUrl),
      ),
    );
  }

  Future<void> _launchPdfUrl(String url) async {
    if (url.isEmpty) return;
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}