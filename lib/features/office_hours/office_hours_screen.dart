/// Professor Office Hours Screen - Ricevimento Docenti

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_models.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/storage/local_cache_service.dart';
import 'office_hours_repository.dart';

/// Office hours repository provider
final officeHoursRepositoryProvider = Provider<OfficeHoursRepository>((ref) {
  final secureStorage = const FlutterSecureStorage();
  final apiClient = ApiClient(secureStorage);
  final cache = LocalCacheService();
  return OfficeHoursRepository(apiClient, cache);
});

/// Office hours state notifier
class OfficeHoursNotifier extends StateNotifier<AsyncValue<OfficeHoursResponse>> {
  final OfficeHoursRepository _repository;
  final Ref _ref;

  OfficeHoursNotifier(this._repository, this._ref) : super(const AsyncValue.loading()) {
    _loadOfficeHours();
  }

  Future<void> _loadOfficeHours() async {
    try {
      final data = await _repository.getOfficeHours();
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> refresh() async {
    try {
      final data = await _repository.refreshOfficeHours();
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final officeHoursProvider = StateNotifierProvider<OfficeHoursNotifier, AsyncValue<OfficeHoursResponse>>((ref) {
  final repository = ref.read(officeHoursRepositoryProvider);
  return OfficeHoursNotifier(repository, ref);
});

class OfficeHoursScreen extends ConsumerWidget {
  const OfficeHoursScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hoursAsync = ref.watch(officeHoursProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ricevimento Docenti'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(officeHoursProvider.notifier).refresh(),
          ),
        ],
      ),
      body: hoursAsync.when(
        data: (response) => _buildHoursList(context, theme, response.slots),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Errore: $e')),
      ),
    );
  }

  Widget _buildHoursList(BuildContext context, ThemeData theme, List<ProfessorOfficeHours> slots) {
    if (slots.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.schedule_outlined, size: 64, color: theme.colorScheme.outline),
            const SizedBox(height: 16),
            Text(
              'Nessun ricevimento programmato',
              style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.outline),
            ),
          ],
        ),
      );
    }

    // Group by professor
    final Map<String, List<ProfessorOfficeHours>> grouped = {};
    for (final slot in slots) {
      grouped.putIfAbsent(slot.professor, () => []).add(slot);
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(officeHoursProvider.notifier).refresh(),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: grouped.keys.length,
        itemBuilder: (context, index) {
          final professor = grouped.keys.elementAt(index);
          final professorSlots = grouped[professor]!;
          return _ProfessorHoursCard(professor: professor, slots: professorSlots);
        },
      ),
    );
  }
}

class _ProfessorHoursCard extends StatelessWidget {
  final String professor;
  final List<ProfessorOfficeHours> slots;

  const _ProfessorHoursCard({required this.professor, required this.slots});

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
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Icon(Icons.person, color: theme.colorScheme.onPrimaryContainer),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    professor,
                    style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 0),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: slots.length,
            separatorBuilder: (_, __) => const Divider(height: 0, indent: 72, endIndent: 16),
            itemBuilder: (context, index) {
              final slot = slots[index];
              return _OfficeHourSlot(slot: slot);
            },
          ),
        ],
      ),
    );
  }
}

class _OfficeHourSlot extends StatelessWidget {
  final ProfessorOfficeHours slot;

  const _OfficeHourSlot({required this.slot});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer.withOpacity(0.3),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(Icons.schedule, color: theme.colorScheme.primary, size: 20),
      ),
      title: Text(
        slot.courseName,
        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          if (slot.startDate != null && slot.endDate != null)
            Text(
              '${DateFormat('dd/MM/yyyy HH:mm').format(slot.startDate!)} - ${DateFormat('HH:mm').format(slot.endDate!)}',
              style: theme.textTheme.bodySmall,
            ),
          if (slot.location != null && slot.location!.isNotEmpty)
            Row(
              children: [
                Icon(Icons.location_on, size: 12, color: theme.colorScheme.outline),
                const SizedBox(width: 4),
                Text(
                  slot.location!,
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                ),
              ],
            ),
          if (slot.type != null && slot.type!.isNotEmpty)
            Text(
              'Tipo: ${slot.type}',
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
            ),
        ],
      ),
      trailing: slot.isActive
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Attivo',
                style: theme.textTheme.labelSmall?.copyWith(color: Colors.green, fontWeight: FontWeight.bold),
              ),
            )
          : null,
    );
  }
}