/// Exam Sessions Screen - Prenotazione Appelli
/// Allows browsing and booking exam sessions

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_models.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/storage/local_cache_service.dart';
import 'exam_sessions_repository.dart';

/// Exam sessions repository provider
final examSessionsRepositoryProvider = Provider<ExamSessionsRepository>((ref) {
  final secureStorage = const FlutterSecureStorage();
  final apiClient = ApiClient(secureStorage);
  final cache = LocalCacheService();
  return ExamSessionsRepository(apiClient, cache);
});

/// Exam sessions state notifier
class ExamSessionsNotifier extends StateNotifier<AsyncValue<ExamSessionsResponse>> {
  final ExamSessionsRepository _repository;
  final Ref _ref;

  ExamSessionsNotifier(this._repository, this._ref) : super(const AsyncValue.loading()) {
    _loadSessions();
  }

  Future<void> _loadSessions() async {
    try {
      final matId = await _ref.read(authRepositoryProvider).matId;
      final careerId = await _ref.read(authRepositoryProvider).careerId;
      if (matId == null || careerId == null) {
        state = const AsyncValue.error('Not authenticated', StackTrace.empty);
        return;
      }
      final data = await _repository.getAvailableSessions(careerId: careerId, matId: matId);
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> refresh() async {
    try {
      final matId = await _ref.read(authRepositoryProvider).matId;
      final careerId = await _ref.read(authRepositoryProvider).careerId;
      if (matId == null || careerId == null) return;
      final data = await _repository.refreshSessions(careerId: careerId, matId: matId);
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> bookSession(ExamSession session) async {
    try {
      final matId = await _ref.read(authRepositoryProvider).matId;
      final careerId = await _ref.read(authRepositoryProvider).careerId;
      if (matId == null || careerId == null) return;
      await _repository.bookSession(
        careerId: careerId,
        adsceId: session.adsceId,
        cmdId: session.appId,
        roundId: session.roundId,
      );
      await refresh();
    } catch (e) {
      // Handle error
    }
  }

  Future<void> cancelBooking(ExamSession session) async {
    try {
      final matId = await _ref.read(authRepositoryProvider).matId;
      final careerId = await _ref.read(authRepositoryProvider).careerId;
      if (matId == null || careerId == null) return;
      await _repository.cancelBooking(
        careerId: careerId,
        adsceId: session.adsceId,
        cmdId: session.appId,
      );
      await refresh();
    } catch (e) {
      // Handle error
    }
  }
}

final examSessionsProvider = StateNotifierProvider<ExamSessionsNotifier, AsyncValue<ExamSessionsResponse>>((ref) {
  final repository = ref.read(examSessionsRepositoryProvider);
  return ExamSessionsNotifier(repository, ref);
});

class ExamSessionsScreen extends ConsumerWidget {
  const ExamSessionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionsAsync = ref.watch(examSessionsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Appelli Disponibili'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(examSessionsProvider.notifier).refresh(),
          ),
        ],
      ),
      body: sessionsAsync.when(
        data: (response) => _buildSessionsList(context, theme, response.sessions, ref),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Errore: $e')),
      ),
    );
  }

  Widget _buildSessionsList(BuildContext context, ThemeData theme, List<ExamSession> sessions, WidgetRef ref) {
    if (sessions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.event_busy, size: 64, color: theme.colorScheme.outline),
            const SizedBox(height: 16),
            Text(
              'Nessun appello disponibile',
              style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.outline),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(examSessionsProvider.notifier).refresh(),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: sessions.length,
        itemBuilder: (context, index) {
          final session = sessions[index];
          return _SessionItem(session: session);
        },
      ),
    );
  }
}

class _SessionItem extends ConsumerWidget {
  final ExamSession session;

  const _SessionItem({required this.session});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isBooked = session.isBooked;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: isBooked ? 2 : 0,
      color: isBooked ? theme.colorScheme.primaryContainer.withOpacity(0.3) : theme.colorScheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isBooked ? BorderSide(color: theme.colorScheme.primary, width: 1) : BorderSide.none,
      ),
      child: ExpansionTile(
        title: Text(
          session.examName,
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${DateFormat('dd/MM/yyyy HH:mm').format(session.examDate ?? DateTime.now())} • ${session.location}',
          style: theme.textTheme.bodySmall,
        ),
        trailing: isBooked
          ? const Icon(Icons.check_circle, color: Colors.green)
          : null,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(),
                _buildInfoRow(context, 'Docente', session.professor),
                _buildInfoRow(context, 'CFU', session.ects.toString()),
                _buildInfoRow(context, 'Tipo', session.type),
                _buildInfoRow(context, 'Iscritti', '${session.totalSeats - session.availableSeats} / ${session.totalSeats}'),
                if (session.bookingStart != null && session.bookingEnd != null)
                  _buildInfoRow(
                    context,
                    'Prenotazioni',
                    '${DateFormat('dd/MM/yyyy').format(session.bookingStart!)} - ${DateFormat('dd/MM/yyyy').format(session.bookingEnd!)}',
                  ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (isBooked && session.canCancel)
                      OutlinedButton(
                        onPressed: () => _confirmAction(context, ref, 'annullare la prenotazione per', () =>
                            ref.read(examSessionsProvider.notifier).cancelBooking(session)),
                        style: OutlinedButton.styleFrom(foregroundColor: theme.colorScheme.error),
                        child: const Text('Annulla Prenotazione'),
                      ),
                    const SizedBox(width: 8),
                    if (!isBooked && session.canBook)
                      FilledButton(
                        onPressed: () => _confirmAction(context, ref, 'prenotarti per', () =>
                            ref.read(examSessionsProvider.notifier).bookSession(session)),
                        child: const Text('Prenota'),
                      ),
                    if (!session.canBook && !isBooked)
                      Text(
                        'Prenotazioni chiuse',
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }

  void _confirmAction(BuildContext context, WidgetRef ref, String action, VoidCallback onConfirm) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Conferma'),
        content: Text('Sei sicuro di voler $action l\'esame "${session.examName}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annulla')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              onConfirm();
            },
            child: const Text('Conferma'),
          ),
        ],
      ),
    );
  }
}