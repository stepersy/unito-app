/// Transcript Screen - Libretto with fl_chart graphs and interactive Grade Simulator

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_models.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/storage/local_cache_service.dart';
import 'transcript_repository.dart';

/// Transcript repository provider
final transcriptRepositoryProvider = Provider<TranscriptRepository>((ref) {
  final secureStorage = const FlutterSecureStorage();
  final apiClient = ApiClient(secureStorage);
  final cache = LocalCacheService();
  return TranscriptRepository(apiClient, cache);
});

/// Transcript state notifier
class TranscriptNotifier extends StateNotifier<AsyncValue<TranscriptResponse>> {
  final TranscriptRepository _repository;
  final Ref _ref;

  TranscriptNotifier(this._repository, this._ref) : super(const AsyncValue.loading()) {
    _loadTranscript();
  }

  Future<void> _loadTranscript() async {
    try {
      final matId = await _ref.read(authRepositoryProvider).matId;
      if (matId == null) {
        state = const AsyncValue.error('Not authenticated', StackTrace.empty);
        return;
      }
      final data = await _repository.getTranscript(matId: matId);
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> refresh() async {
    try {
      final matId = await _ref.read(authRepositoryProvider).matId;
      if (matId == null) return;
      final data = await _repository.refreshTranscript(matId: matId);
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final transcriptProvider = StateNotifierProvider<TranscriptNotifier, AsyncValue<TranscriptResponse>>((ref) {
  final repository = ref.read(transcriptRepositoryProvider);
  return TranscriptNotifier(repository, ref);
});

/// Grade Simulator State
class GradeSimulatorState {
  final int hypotheticalGrade;
  final int hypotheticalEcts;
  final double currentWeightedAvg;
  final int currentEarnedEcts;
  final double projectedWeightedAvg;
  final double projectedGraduationBase;
  final int projectedEarnedEcts;

  GradeSimulatorState({
    required this.hypotheticalGrade,
    required this.hypotheticalEcts,
    required this.currentWeightedAvg,
    required this.currentEarnedEcts,
    required this.projectedWeightedAvg,
    required this.projectedGraduationBase,
    required this.projectedEarnedEcts,
  });

  factory GradeSimulatorState.initial({
    required double currentWeightedAvg,
    required int currentEarnedEcts,
  }) {
    return GradeSimulatorState(
      hypotheticalGrade: 18,
      hypotheticalEcts: 6,
      currentWeightedAvg: currentWeightedAvg,
      currentEarnedEcts: currentEarnedEcts,
      projectedWeightedAvg: currentWeightedAvg,
      projectedGraduationBase: currentWeightedAvg * (110 / 30),
      projectedEarnedEcts: currentEarnedEcts,
    );
  }

  GradeSimulatorState copyWith({
    int? hypotheticalGrade,
    int? hypotheticalEcts,
    double? projectedWeightedAvg,
    double? projectedGraduationBase,
    int? projectedEarnedEcts,
  }) {
    final newGrade = hypotheticalGrade ?? this.hypotheticalGrade;
    final newEcts = hypotheticalEcts ?? this.hypotheticalEcts;

    // Calculate new weighted average
    double newWeightedAvg;
    if (currentEarnedEcts > 0) {
      newWeightedAvg = (currentWeightedAvg * currentEarnedEcts + newGrade * newEcts) /
          (currentEarnedEcts + newEcts);
    } else {
      newWeightedAvg = newGrade.toDouble();
    }

    final newGradBase = newWeightedAvg * (110 / 30);
    final newEarnedEcts = currentEarnedEcts + newEcts;

    return GradeSimulatorState(
      hypotheticalGrade: newGrade,
      hypotheticalEcts: newEcts,
      currentWeightedAvg: currentWeightedAvg,
      currentEarnedEcts: currentEarnedEcts,
      projectedWeightedAvg: newWeightedAvg,
      projectedGraduationBase: newGradBase,
      projectedEarnedEcts: newEarnedEcts,
    );
  }
}

class GradeSimulatorNotifier extends StateNotifier<GradeSimulatorState> {
  GradeSimulatorNotifier({
    required double currentWeightedAvg,
    required int currentEarnedEcts,
  }) : super(GradeSimulatorState.initial(
    currentWeightedAvg: currentWeightedAvg,
    currentEarnedEcts: currentEarnedEcts,
  ));

  void updateGrade(int grade) {
    state = state.copyWith(hypotheticalGrade: grade);
  }

  void updateEcts(int ects) {
    state = state.copyWith(hypotheticalEcts: ects);
  }
}

final gradeSimulatorProvider = StateNotifierProvider.family<
    GradeSimulatorNotifier, GradeSimulatorState,
    ({double currentWeightedAvg, int currentEarnedEcts})>((ref, params) {
  return GradeSimulatorNotifier(
    currentWeightedAvg: params.currentWeightedAvg,
    currentEarnedEcts: params.currentEarnedEcts,
  );
});

/// Transcript Screen Widget
class TranscriptScreen extends ConsumerWidget {
  const TranscriptScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transcriptAsync = ref.watch(transcriptProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Libretto'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(transcriptProvider.notifier).refresh(),
            tooltip: 'Aggiorna',
          ),
        ],
      ),
      body: transcriptAsync.when(
        data: (transcript) => _buildTranscript(context, theme, transcript, ref),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Errore: $e', style: TextStyle(color: theme.colorScheme.error)),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.read(transcriptProvider.notifier).refresh(),
                child: const Text('Riprova'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTranscript(BuildContext context, ThemeData theme, TranscriptResponse transcript, WidgetRef ref) {
    final summary = transcript.summary;
    final exams = transcript.exams;

    return RefreshIndicator(
      onRefresh: () => ref.read(transcriptProvider.notifier).refresh(),
      child: CustomScrollView(
        slivers: [
          // Summary Cards
          SliverToBoxAdapter(
            child: _buildSummaryCards(context, theme, summary),
          ),

          // Grade Distribution Chart
          SliverToBoxAdapter(
            child: _buildGradeChart(context, theme, summary),
          ),

          // Weighted Average Over Time Chart
          SliverToBoxAdapter(
            child: _buildYearlyAverageChart(context, theme, summary),
          ),

          // Grade Simulator
          SliverToBoxAdapter(
            child: _buildGradeSimulator(context, theme, summary, ref),
          ),

          // Exams List
          SliverToBoxAdapter(
            child: _buildExamsList(context, theme, exams),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards(BuildContext context, ThemeData theme, TranscriptSummary summary) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Riepilogo Carriera',
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _SummaryCard(
                  title: 'Media Aritmetica',
                  value: summary.arithmeticAverage.toStringAsFixed(2),
                  icon: Icons.calculate,
                  color: Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SummaryCard(
                  title: 'Media Ponderata',
                  value: summary.weightedAverage.toStringAsFixed(2),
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
                child: _SummaryCard(
                  title: 'Base Laurea',
                  value: summary.graduationBase.toStringAsFixed(1),
                  subtitle: '/ 110',
                  icon: Icons.flag,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SummaryCard(
                  title: 'CFU',
                  value: '${summary.earnedEcts}/${summary.totalEcts}',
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
                child: _SummaryCard(
                  title: 'Superati',
                  value: summary.passedExams.toString(),
                  subtitle: 'esami',
                  icon: Icons.check_circle,
                  color: Colors.green,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SummaryCard(
                  title: 'Mancanti',
                  value: summary.notTakenExams.toString(),
                  subtitle: 'esami',
                  icon: Icons.pending,
                  color: Colors.orange,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGradeChart(BuildContext context, ThemeData theme, TranscriptSummary summary) {
    if (summary.gradeDistribution.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Distribuzione Voti',
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 250,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: (summary.gradeDistribution.map((e) => e.count).reduce((a, b) => a > b ? a : b)).toDouble() * 1.2,
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (group) => theme.colorScheme.inverseSurface,
                    tooltipBorder: BorderSide(color: theme.colorScheme.outline),
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final dist = summary.gradeDistribution[groupIndex];
                      return BarTooltipItem(
                        'Voto ${dist.grade}: ${dist.count} esami',
                        TextStyle(color: theme.colorScheme.onInverseSurface, fontWeight: FontWeight.bold),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        if (value.toInt() >= 0 && value.toInt() < summary.gradeDistribution.length) {
                          return Text(
                            '${summary.gradeDistribution[value.toInt()].grade}',
                            style: theme.textTheme.bodySmall,
                          );
                        }
                        return const Text('');
                      },
                      reservedSize: 30,
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          value.toInt().toString(),
                          style: theme.textTheme.bodySmall,
                        );
                      },
                    ),
                  ),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                barGroups: summary.gradeDistribution.asMap().entries.map((entry) {
                  final index = entry.key;
                  final dist = entry.value;
                  return BarChartGroupData(
                    x: index,
                    barRods: [
                      BarChartRodData(
                        toY: dist.count.toDouble(),
                        color: _getGradeColor(dist.grade),
                        width: 16,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getGradeColor(int grade) {
    if (grade >= 28) return Colors.green;
    if (grade >= 24) return Colors.lightGreen;
    if (grade >= 21) return Colors.amber;
    if (grade >= 18) return Colors.orange;
    return Colors.red;
  }

  Widget _buildYearlyAverageChart(BuildContext context, ThemeData theme, TranscriptSummary summary) {
    if (summary.yearlyAverages.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Andamento Media per Anno',
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 250,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 1,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: theme.colorScheme.outline.withOpacity(0.2),
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index >= 0 && index < summary.yearlyAverages.length) {
                          return Text(
                            '${summary.yearlyAverages[index].year}°',
                            style: theme.textTheme.bodySmall,
                          );
                        }
                        return const Text('');
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          value.toStringAsFixed(1),
                          style: theme.textTheme.bodySmall,
                        );
                      },
                    ),
                  ),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                minX: 0,
                maxX: (summary.yearlyAverages.length - 1).toDouble(),
                minY: 18,
                maxY: 30,
                lineBarsData: [
                  LineChartBarData(
                    spots: summary.yearlyAverages.asMap().entries.map((e) {
                      return FlSpot(e.key.toDouble(), e.value.average);
                    }).toList(),
                    isCurved: true,
                    gradient: LinearGradient(
                      colors: [theme.colorScheme.primary, theme.colorScheme.secondary],
                    ),
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) {
                        return FlDotCirclePainter(
                          radius: 4,
                          color: theme.colorScheme.primary,
                          strokeWidth: 2,
                          strokeColor: theme.colorScheme.surface,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          theme.colorScheme.primary.withOpacity(0.3),
                          theme.colorScheme.primary.withOpacity(0.0),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGradeSimulator(BuildContext context, ThemeData theme, TranscriptSummary summary, WidgetRef ref) {
    final simulator = ref.watch(gradeSimulatorProvider((
      currentWeightedAvg: summary.weightedAverage,
      currentEarnedEcts: summary.earnedEcts,
    )));

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Simulatore Voto Laurea',
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Cosa succede alla mia media e base laurea se prendo X in un esame da Y CFU?',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            elevation: 0,
            color: theme.colorScheme.surfaceContainerHighest,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Current State
                  Row(
                    children: [
                      Expanded(
                        child: _SimulatorMetric(
                          label: 'Media Ponderata Attuale',
                          value: summary.weightedAverage.toStringAsFixed(2),
                          color: Colors.orange,
                        ),
                      ),
                      Expanded(
                        child: _SimulatorMetric(
                          label: 'Base Laurea Attuale',
                          value: summary.graduationBase.toStringAsFixed(1),
                          subtitle: '/ 110',
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      Expanded(
                        child: _SimulatorMetric(
                          label: 'CFU Acquisiti',
                          value: summary.earnedEcts.toString(),
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  // Input Controls
                  Row(
                    children: [
                      Expanded(
                        child: _SimulatorSlider(
                          label: 'Voto Ipotesi',
                          value: simulator.hypotheticalGrade.toDouble(),
                          min: 18,
                          max: 30,
                          divisions: 12,
                          onChanged: (v) => ref.read(gradeSimulatorProvider((
                            currentWeightedAvg: summary.weightedAverage,
                            currentEarnedEcts: summary.earnedEcts,
                          )).notifier).updateGrade(v.toInt()),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _SimulatorSlider(
                          label: 'CFU Esame',
                          value: simulator.hypotheticalEcts.toDouble(),
                          min: 1,
                          max: 12,
                          divisions: 11,
                          onChanged: (v) => ref.read(gradeSimulatorProvider((
                            currentWeightedAvg: summary.weightedAverage,
                            currentEarnedEcts: summary.earnedEcts,
                          )).notifier).updateEcts(v.toInt()),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  // Projected Results
                  Row(
                    children: [
                      Expanded(
                        child: _SimulatorMetric(
                          label: 'Nuova Media Ponderata',
                          value: simulator.projectedWeightedAvg.toStringAsFixed(2),
                          color: Colors.orange,
                          trend: simulator.projectedWeightedAvg - summary.weightedAverage,
                        ),
                      ),
                      Expanded(
                        child: _SimulatorMetric(
                          label: 'Nuova Base Laurea',
                          value: simulator.projectedGraduationBase.toStringAsFixed(1),
                          subtitle: '/ 110',
                          color: theme.colorScheme.primary,
                          trend: simulator.projectedGraduationBase - summary.graduationBase,
                        ),
                      ),
                      Expanded(
                        child: _SimulatorMetric(
                          label: 'Nuovi CFU Totali',
                          value: simulator.projectedEarnedEcts.toString(),
                          color: Colors.green,
                          trend: simulator.projectedEarnedEcts - summary.earnedEcts,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExamsList(BuildContext context, ThemeData theme, List<TranscriptExam> exams) {
    // Group by year
    final examsByYear = <int, List<TranscriptExam>>{};
    for (final exam in exams) {
      examsByYear.putIfAbsent(exam.year, () => []).add(exam);
    }
    final sortedYears = examsByYear.keys.toList()..sort();

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Dettaglio Esami',
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: sortedYears.length,
            separatorBuilder: (_, __) => const SizedBox(height: 16),
            itemBuilder: (context, yearIndex) {
              final year = sortedYears[yearIndex];
              final yearExams = examsByYear[year]!;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$year° Anno',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: yearExams.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, examIndex) {
                      final exam = yearExams[examIndex];
                      return _ExamListItem(exam: exam);
                    },
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Summary Card for Transcript
class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final String? subtitle;
  final IconData icon;
  final Color color;

  const _SummaryCard({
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

/// Exam List Item
class _ExamListItem extends StatelessWidget {
  final TranscriptExam exam;

  const _ExamListItem({required this.exam});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final passed = exam.passed;
    final gradeColor = passed ? Colors.green : Colors.red;

    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Status indicator
            Container(
              width: 4,
              height: 48,
              decoration: BoxDecoration(
                color: exam.status == 'PASSED' ? Colors.green :
                       exam.status == 'FAILED' ? Colors.red :
                       exam.status == 'IN_PROGRESS' ? Colors.orange :
                       theme.colorScheme.outline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 12),
            // Exam info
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
                  Row(
                    children: [
                      if (exam.courseCode.isNotEmpty) ...[
                        Text(
                          exam.courseCode,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Text(
                        '${exam.ects} CFU • ${exam.semester}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.6),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Grade
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (exam.grade != null)
                  Text(
                    exam.grade.toString(),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: gradeColor,
                    ),
                  )
                else
                  Text(
                    '—',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSurface.withOpacity(0.3),
                    ),
                  ),
                Text(
                  exam.status == 'PASSED' ? 'Superato' :
                  exam.status == 'FAILED' ? 'Non superato' :
                  exam.status == 'IN_PROGRESS' ? 'In corso' : 'Da sostenere',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: exam.status == 'PASSED' ? Colors.green :
                           exam.status == 'FAILED' ? Colors.red :
                           exam.status == 'IN_PROGRESS' ? Colors.orange :
                           theme.colorScheme.onSurface.withOpacity(0.6),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Simulator Metric Widget
class _SimulatorMetric extends StatelessWidget {
  final String label;
  final String value;
  final String? subtitle;
  final Color color;
  final double? trend;

  const _SimulatorMetric({
    required this.label,
    required this.value,
    this.subtitle,
    required this.color,
    this.trend,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasTrend = trend != null && trend! != 0;
    final isPositive = trend != null && trend! > 0;

    return Column(
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withOpacity(0.7),
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(width: 4),
              Text(
                subtitle!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                ),
              ),
            ],
          ],
        ),
        if (hasTrend) ...[
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isPositive ? Icons.trending_up : Icons.trending_down,
                size: 14,
                color: isPositive ? Colors.green : Colors.red,
              ),
              const SizedBox(width: 2),
              Text(
                '${isPositive ? '+' : ''}${trend!.toStringAsFixed(trend! == trend!.toInt() ? 0 : 2)}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isPositive ? Colors.green : Colors.red,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Simulator Slider Widget
class _SimulatorSlider extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  const _SimulatorSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
            Text(value.toInt().toString(), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          ],
        ),
        Slider(
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          label: value.toInt().toString(),
          onChanged: onChanged,
        ),
      ],
    );
  }
}