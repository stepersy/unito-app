/// Dashboard Screen - Quick overview with Average/ECTS summary and Upcoming Exams

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_models.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/storage/local_cache_service.dart';
import 'dashboard_repository.dart';

/// Dashboard repository provider
final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  final apiClient = ref.read(authRepositoryProvider);
  // We need to access the apiClient from authRepository
  // Since AuthRepository has a private _apiClient, we'll create a shared provider
  final secureStorage = const FlutterSecureStorage();
  final apiClient = ApiClient(secureStorage);
  final cache = LocalCacheService();
  return DashboardRepository(apiClient, cache);
});

/// Add flutter_secure_storage import to api_client.dart or create a shared provider
/// For now, we'll use the one from auth repository

/// Dashboard state notifier
class DashboardNotifier extends StateNotifier<AsyncValue<DashboardResponse>> {
  final DashboardRepository _repository;
  final Ref _ref;

  DashboardNotifier(this._repository, this._ref) : super(const AsyncValue.loading()) {
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    try {
      final matId = await _ref.read(authRepositoryProvider).matId;
      final careerId = await _ref.read(authRepositoryProvider).careerId;

      if (matId == null || careerId == null) {
        state = const AsyncValue.error('Not authenticated', StackTrace.empty);
        return;
      }

      final data = await _repository.getDashboard(careerId: careerId, matId: matId);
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

      final data = await _repository.refreshDashboard(careerId: careerId, matId: matId);
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final dashboardProvider = StateNotifierProvider<DashboardNotifier, AsyncValue<DashboardResponse>>((ref) {
  final repository = ref.read(dashboardRepositoryProvider);
  return DashboardNotifier(repository, ref);
});

/// Dashboard Screen Widget
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardAsync = ref.watch(dashboardProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(dashboardProvider.notifier).refresh(),
            tooltip: 'Aggiorna',
          ),
        ],
      ),
      body: dashboardAsync.when(
        data: (dashboard) => _buildDashboard(context, theme, dashboard),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Errore: $e', style: TextStyle(color: theme.colorScheme.error)),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.read(dashboardProvider.notifier).refresh(),
                child: const Text('Riprova'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDashboard(BuildContext context, ThemeData theme, DashboardResponse dashboard) {
    return RefreshIndicator(
      onRefresh: () => ref.read(dashboardProvider.notifier).refresh(),
      child: CustomScrollView(
        slivers: [
          // Student Info Header
          SliverToBoxAdapter(
            child: _buildStudentHeader(context, theme, dashboard.student),
          ),

          // Average & ECTS Cards
          SliverToBoxAdapter(
            child: _buildStatsCards(context, theme, dashboard.career),
          ),

          // Upcoming Exams Section
          SliverToBoxAdapter(
            child: _buildUpcomingExams(context, theme, dashboard.upcomingExams),
          ),

          // Recent Results Section
          if (dashboard.recentResults.isNotEmpty)
            SliverToBoxAdapter(
              child: _buildRecentResults(context, theme, dashboard.recentResults),
            ),

          // Agenda Events Section
          if (dashboard.agendaEvents.isNotEmpty)
            SliverToBoxAdapter(
              child: _buildAgendaEvents(context, theme, dashboard.agendaEvents),
            ),
        ],
      ),
    );
  }

  Widget _buildStudentHeader(BuildContext context, ThemeData theme, StudentInfo student) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary,
            theme.colorScheme.primary.withOpacity(0.8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Benvenuto,',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onPrimary.withOpacity(0.8),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            student.displayName,
            style: theme.textTheme.headlineMedium?.copyWith(
              color: theme.colorScheme.onPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Matricola: ${student.matricola}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onPrimary.withOpacity(0.9),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsCards(BuildContext context, ThemeData theme, CareerSummary career) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Panoramica Carriera',
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  title: 'Media Aritmetica',
                  value: career.arithmeticAverage.toStringAsFixed(2),
                  icon: Icons.calculate,
                  color: Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  title: 'Media Ponderata',
                  value: career.weightedAverage.toStringAsFixed(2),
                  icon: Icons.analytics,
                  color: Colors.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  title: 'Base Laurea',
                  value: career.graduationBase.toStringAsFixed(1),
                  subtitle: '/ 110',
                  icon: Icons.flag,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  title: 'CFU',
                  value: '${career.earnedEcts}/${career.totalEcts}',
                  subtitle: 'acquisiti',
                  icon: Icons.school,
                  color: Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  title: 'Esami',
                  value: '${career.passedExams}/${career.totalExams}',
                  subtitle: 'superati',
                  icon: Icons.check_circle,
                  color: Colors.purple,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  title: 'Mancanti',
                  value: career.remainingExams.toString(),
                  subtitle: 'esami',
                  icon: Icons.pending,
                  color: Colors.red,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUpcomingExams(BuildContext context, ThemeData theme, List<ExamSummary> exams) {
    final upcoming = exams.where((e) => e.status == 'AVAILABLE' || e.status == 'BOOKED').toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16).copyWith(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Prossimi Appelli',
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              if (upcoming.isNotEmpty)
                TextButton(
                  onPressed: () {
                    // Navigate to Exams tab
                  },
                  child: const Text('Vedi tutti'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (upcoming.isEmpty)
            _EmptyState(
              icon: Icons.event_available,
              title: 'Nessun appello imminente',
              subtitle: 'Controlla la scheda Esami per le sessioni disponibili',
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: upcoming.take(3).length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final exam = upcoming[index];
                return _ExamCard(exam: exam);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildRecentResults(BuildContext context, ThemeData theme, List<ExamSummary> results) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16).copyWith(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ultimi Esiti',
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: results.take(3).length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final exam = results[index];
              return _ResultCard(exam: exam);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAgendaEvents(BuildContext context, ThemeData theme, List<AgendaEvent> events) {
    final now = DateTime.now();
    final upcoming = events.where((e) => e.startDate.isAfter(now)).take(3).toList();

    if (upcoming.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16).copyWith(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Prossimi Eventi',
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: upcoming.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final event = upcoming[index];
              return _EventCard(event: event);
            },
          ),
        ],
      ),
    );
  }
}

/// Stat Card Widget
class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final String? subtitle;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    this.subtitle,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 24),
                const Spacer(),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(
                subtitle!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              title,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Exam Card for Upcoming Exams
class _ExamCard extends StatelessWidget {
  final ExamSummary exam;

  const _ExamCard({required this.exam});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isBooked = exam.status == 'BOOKED';

    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    exam.examName,
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isBooked ? Colors.green : theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isBooked ? 'Prenotato' : 'Disponibile',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isBooked ? Colors.white : theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.calendar_today, size: 16, color: theme.colorScheme.onSurface.withOpacity(0.6)),
                const SizedBox(width: 8),
                Text(
                  exam.examDate != null
                      ? 'Appello: ${formatDateIt(exam.examDate!, short: true)}'
                      : 'Data da definire',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                  ),
                ),
                const SizedBox(width: 16),
                Icon(Icons.school, size: 16, color: theme.colorScheme.onSurface.withOpacity(0.6)),
                const SizedBox(width: 8),
                Text(
                  '${exam.ects} CFU',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                  ),
                ),
              ],
            ),
            if (exam.bookingDeadline != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.timer, size: 16, color: Colors.orange),
                  const SizedBox(width: 8),
                  Text(
                    'Prenotazione fino al: ${formatDateIt(exam.bookingDeadline!, short: true)}',
                    style: theme.textTheme.bodySmall?.copyWith(color: Colors.orange),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Result Card for Recent Results
class _ResultCard extends StatelessWidget {
  final ExamSummary exam;

  const _ResultCard({required this.exam});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final passed = exam.grade != null && exam.grade! >= 18;
    final gradeColor = passed ? Colors.green : Colors.red;

    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exam.examName,
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Appello del ${exam.examDate != null ? formatDateIt(exam.examDate!, short: true) : 'N/A'}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  exam.grade?.toString() ?? '—',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: gradeColor,
                  ),
                ),
                Text(
                  passed ? 'Superato' : 'Non superato',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: gradeColor,
                  ),
                ),
                if (exam.ects > 0) ...[
                  const SizedBox(height: 4),
                  Text(
                    '+${exam.ects} CFU',
                    style: theme.textTheme.bodySmall?.copyWith(color: Colors.green),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Event Card
class _EventCard extends StatelessWidget {
  final AgendaEvent event;

  const _EventCard({required this.event});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.event, size: 20, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    event.title,
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${formatDateIt(event.startDate)} • ${event.location}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
            if (event.description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                event.description,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Empty State Widget
class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Icon(icon, size: 48, color: theme.colorScheme.onSurface.withOpacity(0.3)),
          const SizedBox(height: 16),
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.6)), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

/// Extension to access formatDateIt from api_models
String formatDateIt(DateTime? date, {bool short = false}) {
  if (date == null) return '-';
  final local = date.toLocal();
  if (short) {
    return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year}';
  }
  const monthNamesIt = [
    '',
    'gennaio', 'febbraio', 'marzo', 'aprile', 'maggio', 'giugno',
    'luglio', 'agosto', 'settembre', 'ottobre', 'novembre', 'dicembre',
  ];
  return '${local.day.toString().padLeft(2, '0')} ${monthNamesIt[local.month]} ${local.year}';
}