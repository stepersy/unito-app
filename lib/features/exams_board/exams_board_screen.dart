/// Exams Board Screen - Bacheca Esiti
/// Allows viewing, accepting, and rejecting exam grades

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_models.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/storage/local_cache_service.dart';
import 'exams_board_repository.dart';

/// Exams board repository provider
final examsBoardRepositoryProvider = Provider<ExamsBoardRepository>((ref) {
  final secureStorage = const FlutterSecureStorage();
  final apiClient = ApiClient(secureStorage);
  final cache = LocalCacheService();
  return ExamsBoardRepository(apiClient, cache);
});

/// Exams board state notifier
class ExamsBoardNotifier extends StateNotifier<AsyncValue<ExamsBoardResponse>> {
  final ExamsBoardRepository _repository;
  final Ref _ref;

  ExamsBoardNotifier(this._repository, this._ref) : super(const AsyncValue.loading()) {
    _loadExamsBoard();
  }

  Future<void> _loadExamsBoard() async {
    try {
      final matId = await _ref.read(authRepositoryProvider).matId;
      if (matId == null) {
        state = const AsyncValue.error('Not authenticated', StackTrace.empty);
        return;
      }
      final data = await _repository.getExamsBoard(matId: matId);
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> refresh() async {
    try {
      final matId = await _ref.read(authRepositoryProvider).matId;
      if (matId == null) return;
      final data = await _repository.refreshExamsBoard(matId: matId);
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> acceptGrade(String applistaId) async {
    try {
      final matId = await _ref.read(authRepositoryProvider).matId;
      if (matId == null) return;
      await _repository.acceptGrade(matId: matId, applistaId: applistaId);
      await refresh();
    } catch (e) {
      // Show error?
    }
  }

  Future<void> rejectGrade(String applistaId) async {
    try {
      final matId = await _ref.read(authRepositoryProvider).matId;
      if (matId == null) return;
      await _repository.rejectGrade(matId: matId, applistaId: applistaId);
      await refresh();
    } catch (e) {
      // Show error?
    }
  }
}

final examsBoardProvider = StateNotifierProvider<ExamsBoardNotifier, AsyncValue<ExamsBoardResponse>>((ref) {
  final repository = ref.read(examsBoardRepositoryProvider);
  return ExamsBoardNotifier(repository, ref);
});

class ExamsBoardScreen extends ConsumerWidget {
  const ExamsBoardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final boardAsync = ref.watch(examsBoardProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bacheca Esiti'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(examsBoardProvider.notifier).refresh(),
          ),
        ],
      ),
      body: boardAsync.when(
        data: (board) => _buildBoard(context, theme, board, ref),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Errore: $e')),
      ),
    );
  }

  Widget _buildBoard(BuildContext context, ThemeData theme, ExamsBoardResponse board, WidgetRef ref) {
    if (board.exams.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.assignment_turned_in_outlined, size: 64, color: theme.colorScheme.outline),
            const SizedBox(height: 16),
            Text(
              'Nessun esito disponibile',
              style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.outline),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(examsBoardProvider.notifier).refresh(),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: board.exams.length,
        itemBuilder: (context, index) {
          final entry = board.exams[index];
          return _ExamBoardItem(entry: entry);
        },
      ),
    );
  }
}

class _ExamBoardItem extends ConsumerWidget {
  final ExamBoardEntry entry;

  const _ExamBoardItem({required this.entry});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isNew = entry.isUnviewed;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: isNew ? 2 : 0,
      color: isNew ? theme.colorScheme.primaryContainer.withOpacity(0.3) : theme.colorScheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isNew ? BorderSide(color: theme.colorScheme.primary, width: 1) : BorderSide.none,
      ),
      child: ExpansionTile(
        title: Row(
          children: [
            if (isNew)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            Expanded(
              child: Text(
                entry.adStuDes,
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            _buildGradeBadge(theme, entry),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '${DateFormat('dd/MM/yyyy').format(entry.examDate ?? DateTime.now())} • ${entry.ects} CFU',
            style: theme.textTheme.bodySmall,
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(),
                _buildInfoRow(context, 'Appello', entry.desAppello),
                if (entry.acceptanceDeadline != null)
                  _buildInfoRow(
                    context,
                    'Scadenza Accettazione',
                    DateFormat('dd/MM/yyyy HH:mm').format(entry.acceptanceDeadline!),
                    color: Colors.red,
                  ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (entry.canReject)
                      OutlinedButton(
                        onPressed: () => _confirmAction(context, ref, 'rifiutare', () =>
                            ref.read(examsBoardProvider.notifier).rejectGrade(entry.applistaId)),
                        style: OutlinedButton.styleFrom(foregroundColor: theme.colorScheme.error),
                        child: const Text('Rifiuta'),
                      ),
                    const SizedBox(width: 8),
                    if (entry.canAccept)
                      FilledButton(
                        onPressed: () => _confirmAction(context, ref, 'accettare', () =>
                            ref.read(examsBoardProvider.notifier).acceptGrade(entry.applistaId)),
                        child: const Text('Accetta'),
                      ),
                    if (!entry.canAccept && entry.isUnviewed)
                      FilledButton(
                        onPressed: () => ref.read(examsBoardProvider.notifier).acceptGrade(entry.applistaId),
                        child: const Text('Segna come visto'),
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

  Widget _buildGradeBadge(ThemeData theme, ExamBoardEntry entry) {
    final grade = entry.grade;
    final passed = entry.passed;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: passed ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        grade?.toString() ?? (passed ? 'IDONEO' : 'NON SUPERATO'),
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.bold,
          color: passed ? Colors.green : Colors.red,
        ),
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, String label, String value, {Color? color}) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodySmall?.copyWith(color: color),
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
        content: Text('Sei sicuro di voler $action questo esito?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annulla')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              onConfirm();
            },
            child: Text('Conferma', style: TextStyle(color: action == 'rifiutare' ? Colors.red : null)),
          ),
        ],
      ),
    );
  }
}