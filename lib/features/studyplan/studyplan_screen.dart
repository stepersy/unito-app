/// Study Plan Screen - Piano di Studi
/// Shows available study plans with exams grouped by year/semester and type

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_models.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/storage/local_cache_service.dart';
import 'studyplan_repository.dart';

/// Study plan repository provider
final studyPlanRepositoryProvider = Provider<StudyPlanRepository>((ref) {
  final secureStorage = const FlutterSecureStorage();
  final apiClient = ApiClient(secureStorage);
  final cache = LocalCacheService();
  return StudyPlanRepository(apiClient, cache);
});

/// Study plan state notifier
class StudyPlanNotifier extends StateNotifier<AsyncValue<StudyPlansResponse>> {
  final StudyPlanRepository _repository;
  final Ref _ref;

  StudyPlanNotifier(this._repository, this._ref) : super(const AsyncValue.loading()) {
    _loadStudyPlans();
  }

  Future<void> _loadStudyPlans() async {
    try {
      final careerId = await _ref.read(authRepositoryProvider).careerId;
      if (careerId == null) {
        state = const AsyncValue.error('Not authenticated', StackTrace.empty);
        return;
      }
      final data = await _repository.getStudyPlans(careerId: careerId);
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> refresh() async {
    try {
      final careerId = await _ref.read(authRepositoryProvider).careerId;
      if (careerId == null) return;
      final data = await _repository.refreshStudyPlans(careerId: careerId);
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final studyPlanProvider = StateNotifierProvider<StudyPlanNotifier, AsyncValue<StudyPlansResponse>>((ref) {
  final repository = ref.read(studyPlanRepositoryProvider);
  return StudyPlanNotifier(repository, ref);
});

/// Study Plan Screen Widget
class StudyPlanScreen extends ConsumerWidget {
  const StudyPlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plansAsync = ref.watch(studyPlanProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Piano di Studi'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(studyPlanProvider.notifier).refresh(),
            tooltip: 'Aggiorna',
          ),
        ],
      ),
      body: plansAsync.when(
        data: (response) => _buildPlansList(context, theme, response.plans, ref),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Errore: $e', style: TextStyle(color: theme.colorScheme.error)),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.read(studyPlanProvider.notifier).refresh(),
                child: const Text('Riprova'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlansList(BuildContext context, ThemeData theme, List<StudyPlan> plans, WidgetRef ref) {
    if (plans.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.menu_book_outlined, size: 64, color: theme.colorScheme.outline),
            const SizedBox(height: 16),
            Text(
              'Nessun piano di studi trovato',
              style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.outline),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(studyPlanProvider.notifier).refresh(),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: plans.length,
        itemBuilder: (context, index) {
          final plan = plans[index];
          return _StudyPlanItem(plan: plan);
        },
      ),
    );
  }
}

class _StudyPlanItem extends StatelessWidget {
  final StudyPlan plan;

  const _StudyPlanItem({required this.plan});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 0,
      color: theme.colorScheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Plan Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        plan.name,
                        style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: _getStatusColor(plan.status, theme).withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        plan.status,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: _getStatusColor(plan.status, theme),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'A.A. ${plan.academicYear}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 0),
          // Exams grouped by year
          ..._buildYearGroups(context, theme, plan.exams),
        ],
      ),
    );
  }

  List<Widget> _buildYearGroups(BuildContext context, ThemeData theme, List<StudyPlanExam> exams) {
    // Group by year
    final examsByYear = <int, List<StudyPlanExam>>{};
    for (final exam in exams) {
      examsByYear.putIfAbsent(exam.year, () => []).add(exam);
    }
    final sortedYears = examsByYear.keys.toList()..sort();

    return sortedYears.map((year) {
      final yearExams = examsByYear[year]!;
      // Group by type within year
      final mandatory = yearExams.where((e) => e.type == 'MANDATORY').toList();
      final choice = yearExams.where((e) => e.type == 'CHOICE').toList();
      final elective = yearExams.where((e) => e.type == 'ELECTIVE').toList();

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Text(
              '$year° Anno',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          if (mandatory.isNotEmpty)
            _buildTypeSection(context, theme, 'Obbligatori', mandatory, Colors.blue),
          if (choice.isNotEmpty)
            _buildTypeSection(context, theme, 'A Scelta', choice, Colors.orange),
          if (elective.isNotEmpty)
            _buildTypeSection(context, theme, 'Liberi', elective, Colors.green),
        ],
      );
    }).toList();
  }

  Widget _buildTypeSection(
    BuildContext context,
    ThemeData theme,
    String typeLabel,
    List<StudyPlanExam> exams,
    Color typeColor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: typeColor, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Text(
                typeLabel,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: typeColor,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '(${exams.length})',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                ),
              ),
            ],
          ),
        ),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: exams.length,
          separatorBuilder: (_, __) => const SizedBox(height: 4),
          itemBuilder: (context, index) {
            final exam = exams[index];
            return _ExamItem(exam: exam, typeColor: typeColor);
          },
        ),
      ],
    );
  }

  Color _getStatusColor(String status, ThemeData theme) {
    switch (status.toUpperCase()) {
      case 'APPROVED':
      case 'APPROVATO':
        return Colors.green;
      case 'PENDING':
      case 'IN ATTESA':
        return Colors.orange;
      case 'DRAFT':
      case 'BOZZA':
        return Colors.blue;
      case 'REJECTED':
      case 'RIFIUTATO':
        return Colors.red;
      default:
        return theme.colorScheme.primary;
    }
  }
}

class _ExamItem extends StatelessWidget {
  final StudyPlanExam exam;
  final Color typeColor;

  const _ExamItem({required this.exam, required this.typeColor});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSelected = exam.selected;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isSelected
            ? typeColor.withOpacity(0.1)
            : theme.colorScheme.surfaceContainerHighest.withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
        border: isSelected ? Border.all(color: typeColor, width: 1) : null,
      ),
      child: Row(
        children: [
          // Selection indicator
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? typeColor : theme.colorScheme.outline,
                width: 2,
              ),
              color: isSelected ? typeColor : Colors.transparent,
            ),
            child: isSelected
                ? const Icon(Icons.check, size: 16, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 12),
          // Exam info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  exam.examName,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: isSelected ? typeColor : theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: typeColor.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${exam.ects} CFU',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: typeColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${exam.semester}° Semestre',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (isSelected)
            Icon(Icons.check_circle, color: typeColor, size: 24),
        ],
      ),
    );
  }
}