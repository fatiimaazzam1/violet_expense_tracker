import 'package:decimal/decimal.dart';

import '../../domain/models/transaction.dart';

// Type alias representing exact lifetime income and expense totals.
typedef CashLifetimeTotals = ({Decimal income, Decimal expense});

abstract interface class TransactionRepository {
  Future<Transaction?> findById(String id);

  // Returns null when Cash is absent and zero totals
  // when Cash has no movements.
  Future<CashLifetimeTotals?> getCashLifetimeTotals();
}
