/// Payments Screen - Tasse e Pagamenti (PagoPA)

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/api/api_client.dart';
import '../../core/api/api_models.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/storage/local_cache_service.dart';
import 'payments_repository.dart';

/// Payments repository provider
final paymentsRepositoryProvider = Provider<PaymentsRepository>((ref) {
  final secureStorage = const FlutterSecureStorage();
  final apiClient = ApiClient(secureStorage);
  final cache = LocalCacheService();
  return PaymentsRepository(apiClient, cache);
});

/// Payments state notifier
class PaymentsNotifier extends StateNotifier<AsyncValue<PaymentsOverviewResponse>> {
  final PaymentsRepository _repository;
  final Ref _ref;

  PaymentsNotifier(this._repository, this._ref) : super(const AsyncValue.loading()) {
    _loadPayments();
  }

  Future<void> _loadPayments() async {
    try {
      final matId = await _ref.read(authRepositoryProvider).matId;
      if (matId == null) {
        state = const AsyncValue.error('Not authenticated', StackTrace.empty);
        return;
      }
      final data = await _repository.getPayments(matId: matId);
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> refresh() async {
    try {
      final matId = await _ref.read(authRepositoryProvider).matId;
      if (matId == null) return;
      final data = await _repository.refreshPayments(matId: matId);
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final paymentsProvider = StateNotifierProvider<PaymentsNotifier, AsyncValue<PaymentsOverviewResponse>>((ref) {
  final repository = ref.read(paymentsRepositoryProvider);
  return PaymentsNotifier(repository, ref);
});

class PaymentsScreen extends ConsumerWidget {
  const PaymentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paymentsAsync = ref.watch(paymentsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasse e Pagamenti'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(paymentsProvider.notifier).refresh(),
          ),
        ],
      ),
      body: paymentsAsync.when(
        data: (response) => _buildPaymentsList(context, theme, response.years, ref),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Errore: $e')),
      ),
    );
  }

  Widget _buildPaymentsList(BuildContext context, ThemeData theme, List<PaymentYear> years, WidgetRef ref) {
    if (years.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.payments_outlined, size: 64, color: theme.colorScheme.outline),
            const SizedBox(height: 16),
            Text(
              'Nessun pagamento trovato',
              style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.outline),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(paymentsProvider.notifier).refresh(),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: years.length,
        itemBuilder: (context, index) {
          final year = years[index];
          return _PaymentYearItem(year: year);
        },
      ),
    );
  }
}

class _PaymentYearItem extends StatelessWidget {
  final PaymentYear year;

  const _PaymentYearItem({required this.year});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPending = year.dueAmount > 0;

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
                Text(
                  'A.A. ${year.year}',
                  style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                if (isPending)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Pendente',
                      style: theme.textTheme.labelSmall?.copyWith(color: Colors.orange, fontWeight: FontWeight.bold),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Regolare',
                      style: theme.textTheme.labelSmall?.copyWith(color: Colors.green, fontWeight: FontWeight.bold),
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 0),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: year.installments.length,
            separatorBuilder: (_, __) => const Divider(height: 0, indent: 16, endIndent: 16),
            itemBuilder: (context, index) {
              final installment = year.installments[index];
              return _InstallmentItem(installment: installment);
            },
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Totale Pagato:', style: theme.textTheme.bodyMedium),
                Text(
                  '€ ${year.paidAmount.toStringAsFixed(2)}',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: Colors.green),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InstallmentItem extends StatelessWidget {
  final PaymentInstallment installment;

  const _InstallmentItem({required this.installment});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPaid = installment.paid;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      title: Text(
        installment.description,
        style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          if (installment.dueDate != null)
            Text(
              'Scadenza: ${DateFormat('dd/MM/yyyy').format(installment.dueDate!)}',
              style: theme.textTheme.bodySmall,
            ),
          if (installment.iuvCode != null)
            Text(
              'IUV: ${installment.iuvCode}',
              style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
            ),
        ],
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '€ ${installment.amount.toStringAsFixed(2)}',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: isPaid ? Colors.green : Colors.red,
            ),
          ),
          const SizedBox(height: 4),
          Icon(
            isPaid ? Icons.check_circle : Icons.error_outline,
            size: 16,
            color: isPaid ? Colors.green : Colors.red,
          ),
        ],
      ),
      onTap: !isPaid ? () => _showPaymentOptions(context) : null,
    );
  }

  void _showPaymentOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Opzioni Pagamento',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 24),
              ListTile(
                leading: const Icon(Icons.payment),
                title: const Text('Paga con PagoPA'),
                subtitle: const Text('Verrai reindirizzato al portale MyEsse3'),
                trailing: const Icon(Icons.open_in_new),
                onTap: () {
                  Navigator.pop(context);
                  _launchPaymentUrl();
                },
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.download),
                title: const Text('Scarica Avviso di Pagamento'),
                subtitle: const Text('Scarica il PDF per pagare in banca o tabaccheria'),
                onTap: () {
                  Navigator.pop(context);
                  // Implement PDF download
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _launchPaymentUrl() async {
    final url = Uri.parse('https://unito.esse3.cineca.it/auth/pagoPA/redirect');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }
}