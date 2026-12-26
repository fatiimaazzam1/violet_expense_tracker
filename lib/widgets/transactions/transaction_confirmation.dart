import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../controllers/transaction_controller.dart';
import '../../domain/money/usd_amount.dart';
import '../../repositories/contracts/transaction_repository.dart';

/// Resolve a write preview outside the database transaction. Each replacement
/// from the repository needs its own decision, even after a previous approval.
Future<({bool saved, String? error})> resolveTransactionWrite(
  BuildContext context,
  TransactionController controller,
  Future<TransactionWriteResult?> submission,
) async {
  var result = await submission;
  const cancelled = (saved: false, error: null);
  var renewed = false;
  while (result is TransactionConfirmationRequired) {
    final request = result;
    if (!context.mounted || ModalRoute.of(context)?.isCurrent != true) {
      controller.cancelConfirmation(request);
      return cancelled;
    }
    if (!identical(controller.pendingConfirmation.value, request)) {
      return cancelled;
    }
    final approved = await _askForConfirmation(
      context,
      request,
      renewed: renewed,
    );
    if (!context.mounted ||
        approved != true ||
        ModalRoute.of(context)?.isCurrent != true) {
      controller.cancelConfirmation(request);
      return cancelled;
    }
    if (!identical(controller.pendingConfirmation.value, request)) {
      return cancelled;
    }
    renewed = true;
    result = await controller.confirmTransaction(request);
    if (result == null) {
      // Release only this preview so a retry starts from the current draft.
      final error = controller.writeError.value ?? 'Please try again.';
      controller.cancelConfirmation(request);
      return (saved: false, error: error);
    }
  }
  if (result is TransactionSaved) return (saved: true, error: null);
  return (
    saved: false,
    error: controller.writeError.value ?? 'Please try again.',
  );
}

Future<bool?> _askForConfirmation(
  BuildContext context,
  TransactionConfirmationRequired request, {
  required bool renewed,
}) {
  final deleting = request.proposed == null;
  final previous = request.previous;
  final warning = request.needsDeficitWarning;
  // A second tap during the exit animation must not pop the form beneath it.
  var answered = false;
  void answer(bool approved) {
    if (answered) return;
    answered = true;
    Get.back<bool>(result: approved);
  }

  return Get.dialog<bool>(
    AlertDialog(
      title: Text(
        deleting
            ? 'Delete transaction?'
            : warning
            ? 'Negative Cash balance'
            : 'Balance changed',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (renewed) ...[
              const Text(
                'The saved data changed. Review the updated amounts before confirming again.',
              ),
              const SizedBox(height: 12),
            ],
            if (deleting && previous != null) ...[
              Text(
                'Permanently delete this ${previous.type.name} of '
                '${UsdAmount.format(previous.amount)} dated '
                '${DateFormat.yMMMd('en_US').format(previous.date.toLocal())}?',
              ),
              if (previous.note?.trim().isNotEmpty == true)
                Text(previous.note!),
              const SizedBox(height: 12),
              const Text('This cannot be undone.'),
              if (warning)
                Text(
                  'Negative Cash balance',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              const SizedBox(height: 12),
            ],
            Text(
              'Current balance: ${UsdAmount.format(request.current)}\n'
              '${deleting ? 'After deletion' : 'After saving'}: ${UsdAmount.format(request.projected)}',
            ),
            if (!deleting) ...[
              const SizedBox(height: 16),
              const Text('Do you want to save this transaction?'),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => answer(false), child: const Text('Cancel')),
        FilledButton(
          onPressed: () => answer(true),
          child: Text(deleting ? 'Delete' : 'Confirm'),
        ),
      ],
    ),
    barrierDismissible: false,
  );
}
