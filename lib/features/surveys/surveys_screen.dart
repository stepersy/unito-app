/// Surveys Screen - Questionari Didattica

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_models.dart';
import '../../core/storage/local_cache_service.dart';
import 'surveys_repository.dart';

/// Surveys repository provider
final surveysRepositoryProvider = Provider<SurveysRepository>((ref) {
  final secureStorage = const FlutterSecureStorage();
  final apiClient = ApiClient(secureStorage);
  final cache = LocalCacheService();
  return SurveysRepository(apiClient, cache);
});

/// Surveys state notifier
class SurveysNotifier extends StateNotifier<AsyncValue<SurveysResponse>> {
  final SurveysRepository _repository;

  SurveysNotifier(this._repository) : super(const AsyncValue.loading()) {
    _loadSurveys();
  }

  Future<void> _loadSurveys() async {
    try {
      final data = await _repository.getSurveys();
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> refresh() async {
    try {
      final data = await _repository.refreshSurveys();
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final surveysProvider = StateNotifierProvider<SurveysNotifier, AsyncValue<SurveysResponse>>((ref) {
  final repository = ref.read(surveysRepositoryProvider);
  return SurveysNotifier(repository);
});

class SurveysScreen extends ConsumerWidget {
  const SurveysScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final surveysAsync = ref.watch(surveysProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Questionari Didattica'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(surveysProvider.notifier).refresh(),
          ),
        ],
      ),
      body: surveysAsync.when(
        data: (response) => _buildSurveysList(context, theme, response.surveys, ref),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Errore: $e')),
      ),
    );
  }

  Widget _buildSurveysList(BuildContext context, ThemeData theme, List<Survey> surveys, WidgetRef ref) {
    if (surveys.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.rate_review_outlined, size: 64, color: theme.colorScheme.outline),
            const SizedBox(height: 16),
            Text(
              'Nessun questionario da compilare',
              style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.outline),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(surveysProvider.notifier).refresh(),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: surveys.length,
        itemBuilder: (context, index) {
          final survey = surveys[index];
          return _SurveyItem(survey: survey);
        },
      ),
    );
  }
}

class _SurveyItem extends StatelessWidget {
  final Survey survey;

  const _SurveyItem({required this.survey});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isCompleted = survey.completed;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: theme.colorScheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        title: Text(
          survey.title,
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            if (survey.description.isNotEmpty)
              Text(
                survey.description,
                style: theme.textTheme.bodySmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            if (survey.deadline != null)
              Text(
                'Scadenza: ${DateFormat('dd/MM/yyyy').format(survey.deadline!)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: (survey.deadline!.difference(DateTime.now()).inDays < 3)
                      ? Colors.red
                      : theme.colorScheme.outline,
                ),
              ),
          ],
        ),
        trailing: isCompleted
            ? const Icon(Icons.check_circle, color: Colors.green)
            : Icon(Icons.pending_actions, color: theme.colorScheme.primary),
        onTap: () => _launchSurveyUrl(survey.surveyUrl),
      ),
    );
  }

  Future<void> _launchSurveyUrl(String url) async {
    if (url.isEmpty) return;
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}