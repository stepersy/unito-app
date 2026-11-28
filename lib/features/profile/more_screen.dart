/// Profile / More Screen - Settings, Profile Info, and Logout

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_models.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/storage/local_cache_service.dart';
import '../payments/payments_screen.dart';
import '../studyplan/studyplan_screen.dart';
import '../inbox/inbox_screen.dart';
import '../office_hours/office_hours_screen.dart';
import '../attendance/attendance_screen.dart';
import '../surveys/surveys_screen.dart';
import 'profile_repository.dart';

/// Profile repository provider
final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final secureStorage = const FlutterSecureStorage();
  final apiClient = ApiClient(secureStorage);
  final cache = LocalCacheService();
  return ProfileRepository(apiClient, cache);
});

/// Profile state provider
final profileProvider = FutureProvider<AnagraficaResponse>((ref) async {
  final repository = ref.read(profileRepositoryProvider);
  return repository.getAnagrafica();
});

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(profileProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profilo e Impostazioni'),
      ),
      body: ListView(
        children: [
          // Profile Header
          profileAsync.when(
            data: (profile) => _buildProfileHeader(context, theme, profile),
            loading: () => const _ProfileHeaderPlaceholder(),
            error: (e, st) => const _ProfileHeaderPlaceholder(hasError: true),
          ),

          const SizedBox(height: 16),

          // Sections
          _buildSectionHeader(context, 'Account'),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Dettagli Anagrafici'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showAnagraficaDetails(context, profileAsync.value),
          ),
          ListTile(
            leading: const Icon(Icons.payments_outlined),
            title: const Text('Tasse e Pagamenti'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PaymentsScreen()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.menu_book_outlined),
            title: const Text('Piano di Studi'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const StudyPlanScreen()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.mail_outline),
            title: const Text('Messaggi'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const InboxScreen()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.schedule_outlined),
            title: const Text('Ricevimento Docenti'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const OfficeHoursScreen()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.assignment_outlined),
            title: const Text('Attestati di Presenza'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AttendanceScreen()),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.rate_review_outlined),
            title: const Text('Questionari Didattica'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SurveysScreen()),
            ),
          ),

          const Divider(),
          _buildSectionHeader(context, 'Impostazioni'),
          SwitchListTile(
            secondary: const Icon(Icons.dark_mode_outlined),
            title: const Text('Tema AMOLED'),
            subtitle: const Text('Sfondo nero puro per schermi OLED'),
            value: true, // Should be connected to a theme provider
            onChanged: (value) {},
          ),
          ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: const Text('Notifiche'),
            subtitle: const Text('Nuovi voti e scadenze appelli'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {},
          ),

          const Divider(),
          _buildSectionHeader(context, 'App'),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Informazioni'),
            subtitle: const Text('Versione 1.0.0'),
            onTap: () {},
          ),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Logout', style: TextStyle(color: Colors.red)),
            onTap: () => _confirmLogout(context, ref),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileHeader(BuildContext context, ThemeData theme, AnagraficaResponse profile) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 40,
            backgroundColor: theme.colorScheme.primary,
            child: Text(
              profile.name.substring(0, 1) + profile.surname.substring(0, 1),
              style: theme.textTheme.headlineMedium?.copyWith(color: theme.colorScheme.onPrimary),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            profile.displayName,
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Matr. ${profile.matricola}',
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.6)),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              profile.courseName,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  void _showAnagraficaDetails(BuildContext context, AnagraficaResponse? profile) {
    if (profile == null) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => ListView(
          controller: scrollController,
          padding: const EdgeInsets.all(24),
          children: [
            Text('Dettagli Anagrafici', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            _buildDetailRow(context, 'Nome', profile.name),
            _buildDetailRow(context, 'Cognome', profile.surname),
            _buildDetailRow(context, 'Codice Fiscale', profile.fiscalCode),
            _buildDetailRow(context, 'Data di Nascita', profile.birthDate),
            _buildDetailRow(context, 'Luogo di Nascita', profile.birthPlace),
            _buildDetailRow(context, 'Email', profile.email),
            _buildDetailRow(context, 'Residenza', profile.residence),
            _buildDetailRow(context, 'Stato Carriera', profile.status),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.outline)),
          const SizedBox(height: 4),
          Text(value, style: theme.textTheme.bodyLarge),
          const Divider(),
        ],
      ),
    );
  }

  void _confirmLogout(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Sei sicuro di voler uscire?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annulla')),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ref.read(authProvider.notifier).logout();
            },
            child: const Text('Logout', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

class _ProfileHeaderPlaceholder extends StatelessWidget {
  final bool hasError;
  const _ProfileHeaderPlaceholder({this.hasError = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      height: 200,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Center(
        child: hasError
          ? const Text('Errore nel caricamento del profilo')
          : const CircularProgressIndicator(),
      ),
    );
  }
}