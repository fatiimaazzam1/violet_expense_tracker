import 'package:decimal/decimal.dart';

import '../../domain/models/transaction.dart';
import '../../domain/money/financial_effects.dart';

typedef CashLifetimeTotals = ({Decimal income, Decimal expense});

sealed class TransactionWriteResult {
  const TransactionWriteResult();
}

final class TransactionSaved extends TransactionWriteResult {
  const TransactionSaved(this.transaction);

  // The saved record, or the removed record for a deletion.
  final Transaction transaction;
}

final class TransactionConfirmationRequired extends TransactionWriteResult {
  const TransactionConfirmationRequired({
    required this.previous,
    required this.proposed,
    required this.current,
    required this.projected,
  });

  final Transaction? previous;
  final Transaction? proposed;
  final Decimal current;
  final Decimal projected;

  bool get needsDeficitWarning =>
      requiresDeficitWarning(current: current, projected: projected);
}

abstract interface class TransactionRepository {
  Future<Transaction?> findById(String id);

  Future<List<Transaction>> getTransactions();

  Stream<List<Transaction>> watchTransactions();

  // Returns null when Cash is absent and zero totals
  // when Cash has no movements.
  Future<CashLifetimeTotals?> getCashLifetimeTotals();

  // Supply a fresh ID for an add and the persisted ID for an edit.
  Future<TransactionWriteResult> addTransaction(Transaction transaction);

  Future<TransactionWriteResult> updateTransaction(Transaction transaction);

  // Every deletion requires confirmation, even when it improves Cash.
  Future<TransactionWriteResult> deleteTransaction(String id);

  // Call only after explicit approval. A changed preview needs new approval.
  Future<TransactionWriteResult> confirmTransaction(
    TransactionConfirmationRequired confirmation,
  );
}
