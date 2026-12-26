import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../controllers/cash_balance_controller.dart';
import '../controllers/transaction_controller.dart';
import '../controllers/typed_category_controller.dart';
import '../domain/models/transaction_type.dart';
import '../routes/app_routes.dart';
import '../widgets/categories/category_icon.dart';
import '../widgets/transactions/transaction_confirmation.dart';
import '../widgets/transactions/transaction_tile.dart';

class TransactionDetailsView extends StatefulWidget {
  const TransactionDetailsView({required this.transactionId, super.key});

  final String? transactionId;

  @override
  State<TransactionDetailsView> createState() => _TransactionDetailsViewState();
}

class _TransactionDetailsViewState extends State<TransactionDetailsView> {
  final controller = Get.find<TransactionController>();
  final categories = Get.find<TypedCategoryController>();
  bool _deleting = false;
  String? _deleteError;

  Future<void> _edit(String id) async {
    if (_deleting || controller.isSaving.value) return;
    setState(() => _deleteError = null);
    final saved = await Get.toNamed<dynamic>(
      AppRoutes.editTransaction,
      arguments: id,
    );
    if (!mounted || saved != true) return;
    _afterSuccess('Transaction updated');
  }

  Future<void> _delete(String id) async {
    if (_deleting || controller.isSaving.value) return;
    setState(() {
      _deleting = true;
      _deleteError = null;
    });
    try {
      // The repository previews every deletion, including ordinary deletions.
      final outcome = await resolveTransactionWrite(
        context,
        controller,
        controller.deleteTransaction(id),
      );
      if (!mounted) return;
      if (outcome.saved) {
        _afterSuccess('Transaction deleted');
        Navigator.of(context).pop();
      } else {
        _deleteError = outcome.error;
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  void _afterSuccess(String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
    // Keep the shell's temporary Cash read in sync with committed changes.
    unawaited(Get.find<CashBalanceController>().loadCashBalance());
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_deleting,
      child: Scaffold(
        appBar: AppBar(title: const Text('Transaction Details')),
        body: SafeArea(
          child: Obx(() {
            if (controller.isLoading.value || categories.isLoading.value) {
              return const Center(child: CircularProgressIndicator());
            }
            final error = controller.error.value ?? categories.error.value;
            if (error != null) {
              return Center(
                child: TextButton.icon(
                  onPressed: controller.error.value != null
                      ? controller.retry
                      : categories.retry,
                  icon: const Icon(Icons.refresh),
                  label: Text('$error Retry'),
                ),
              );
            }

            // Look up the stable ID on each snapshot, independently of tab filters.
            final entry = controller.transactions.firstWhereOrNull(
              (row) => row.id == widget.transactionId,
            );
            if (entry == null) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Transaction not found'),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Back to Transactions'),
                    ),
                  ],
                ),
              );
            }

            final category = categories.categories.firstWhereOrNull(
              (label) => label.id == entry.categoryId,
            );
            final busy = _deleting || controller.isSaving.value;
            final theme = Theme.of(context);
            final note = entry.note?.trim();
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Card(
                  margin: EdgeInsets.zero,
                  color: theme.colorScheme.surfaceContainerLow,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Text(
                          entry.type == TransactionType.income
                              ? 'Income'
                              : 'Expense',
                        ),
                        const SizedBox(height: 8),
                        TransactionAmount(
                          transaction: entry,
                          style: theme.textTheme.headlineMedium,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: CategoryIcon(
                    iconKey: category?.iconKey ?? 'category',
                  ),
                  title: const Text('Category'),
                  subtitle: Text(category?.name ?? 'Category unavailable'),
                ),
                ListTile(
                  leading: const Icon(Icons.calendar_today_outlined),
                  title: const Text('Date'),
                  subtitle: Text(
                    DateFormat.yMMMd('en_US').format(entry.date.toLocal()),
                  ),
                ),
                if (note != null && note.isNotEmpty)
                  ListTile(
                    leading: const Icon(Icons.notes_outlined),
                    title: const Text('Note'),
                    subtitle: Text(note),
                  ),
                const SizedBox(height: 20),
                if (_deleteError != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      _deleteError!,
                      key: const Key('transaction.deleteError'),
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                FilledButton.icon(
                  key: const Key('transaction.edit'),
                  onPressed: busy ? null : () => _edit(entry.id),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const Key('transaction.delete'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                  ),
                  onPressed: busy ? null : () => _delete(entry.id),
                  icon: const Icon(Icons.delete_outline),
                  label: Text(
                    _deleteError == null ? 'Delete' : 'Retry deletion',
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}
