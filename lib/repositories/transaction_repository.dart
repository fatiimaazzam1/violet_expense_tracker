import '../domain/models/transaction.dart';

typedef CashLifetimeTotals = ({int incomeCents, int expenseCents});

abstract interface class TransactionRepository {
  Future<Transaction?> findById(String id);

  /// Returns null when Cash is absent and zero totals when Cash has no movements.
  Future<CashLifetimeTotals?> getCashLifetimeTotals();
}
