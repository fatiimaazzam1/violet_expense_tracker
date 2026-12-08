import '../../database/daos/transaction_dao.dart';
import '../../database/utils/storage_codes.dart';
import '../../domain/models/transaction.dart';
import '../contracts/transaction_repository.dart';
import 'read_from_database.dart';
import 'row_mappers.dart';

final class DriftTransactionRepository implements TransactionRepository {
  DriftTransactionRepository(this._dao);

  final TransactionDao _dao;

  @override
  Future<Transaction?> findById(String id) async {
    const operation = 'findTransactionById';

    final row = await readFromDatabase(operation, () => _dao.findById(id));

    return row == null
        ? null
        : mapPersistedRow(operation, () => mapTransaction(row));
  }

  // Retrieves the exact Decimal lifetime totals for Cash.
  @override
  Future<CashLifetimeTotals?> getCashLifetimeTotals() => readFromDatabase(
    'getCashLifetimeTotals',
    () => _dao.lifetimeTotals(cashAccountId),
  );
}
