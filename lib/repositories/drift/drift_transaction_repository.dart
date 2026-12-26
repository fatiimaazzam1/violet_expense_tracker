import '../../database/app_database.dart';
import '../../database/daos/transaction_dao.dart';
import '../../database/utils/storage_codes.dart';
import '../../domain/models/transaction.dart';
import '../../domain/money/financial_effects.dart';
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

  @override
  Future<List<Transaction>> getTransactions() async {
    const operation = 'getTransactions';
    final rows = await readFromDatabase(operation, _dao.getTransactions);
    return mapPersistedRow(operation, () => rows.map(mapTransaction).toList());
  }

  @override
  Stream<List<Transaction>> watchTransactions() {
    const operation = 'watchTransactions';
    return watchFromDatabase(operation, _dao.watchTransactions).map(
      (rows) =>
          mapPersistedRow(operation, () => rows.map(mapTransaction).toList()),
    );
  }

  @override
  Future<CashLifetimeTotals?> getCashLifetimeTotals() => readFromDatabase(
    'getCashLifetimeTotals',
    () => _dao.lifetimeTotals(cashAccountId),
  );

  @override
  Future<TransactionWriteResult> addTransaction(Transaction transaction) =>
      _write('addTransaction', transaction.id, transaction, adding: true);

  @override
  Future<TransactionWriteResult> updateTransaction(Transaction transaction) =>
      _write('updateTransaction', transaction.id, transaction);

  @override
  Future<TransactionWriteResult> deleteTransaction(String id) =>
      _write('deleteTransaction', id, null);

  @override
  Future<TransactionWriteResult> confirmTransaction(
    TransactionConfirmationRequired confirmation,
  ) async {
    final id = confirmation.previous?.id ?? confirmation.proposed?.id;
    if (id == null ||
        (confirmation.proposed != null && confirmation.proposed!.id != id)) {
      throw ArgumentError('Invalid transaction confirmation.');
    }
    return _write(
      'confirmTransaction',
      id,
      confirmation.proposed,
      adding: confirmation.previous == null,
      confirmation: confirmation,
    );
  }

  Future<TransactionWriteResult> _write(
    String operation,
    String id,
    Transaction? proposed, {
    bool adding = false,
    TransactionConfirmationRequired? confirmation,
  }) => runDatabaseOperation(
    operation,
    () => _dao.attachedDatabase.transaction(() async {
      final existing = await _dao.findById(id);
      if (adding && existing != null) {
        throw ArgumentError('Transaction already exists.');
      }
      if (!adding && existing == null) {
        throw ArgumentError('Transaction does not exist.');
      }
      final previous = existing == null
          ? null
          : mapPersistedRow(operation, () => mapTransaction(existing));
      if (proposed != null) {
        await _validateAssignment(proposed, previous);
      }

      final cash = await _dao.findAccount(cashAccountId);
      final totals = await _dao.lifetimeTotals(cashAccountId);
      if (cash == null || totals == null) {
        throw ArgumentError('Cash account does not exist.');
      }
      final current = currentBalance(
        openingBalance: mapPersistedRow(
          operation,
          () => mapAccount(cash),
        ).openingBalance,
        lifetimeIncome: totals.income,
        lifetimeExpense: totals.expense,
      );
      final projected = projectedBalance(
        current: current,
        oldEffect: previous == null ? null : signedEffect(previous),
        newEffect: proposed == null ? null : signedEffect(proposed),
      );
      final preview = TransactionConfirmationRequired(
        previous: previous,
        proposed: proposed,
        current: current,
        projected: projected,
      );

      if (confirmation == null) {
        if (proposed == null || preview.needsDeficitWarning) return preview;
      } else if (confirmation.current != current ||
          confirmation.projected != projected ||
          (confirmation.previous != null &&
              _toRow(confirmation.previous!) != existing)) {
        return preview;
      }

      if (adding) {
        await _dao.insertTransaction(_toRow(proposed!));
      } else {
        final affected = proposed == null
            ? await _dao.deleteTransaction(id)
            : await _dao.updateTransaction(_toRow(proposed));
        if (affected != 1) {
          throw StateError('Expected to change exactly one transaction.');
        }
      }
      return TransactionSaved(proposed ?? previous!);
    }),
  );

  Future<void> _validateAssignment(
    Transaction entry,
    Transaction? previous,
  ) async {
    if (entry.accountId != cashAccountId) {
      throw ArgumentError('Transactions must reference Cash.');
    }
    final date = entry.date.toLocal();
    final day = DateTime(date.year, date.month, date.day);
    if (date.year < 0 || day.isAfter(DateTime.now())) {
      throw ArgumentError('Use today or a previous local calendar date.');
    }
    final note = entry.note;
    if (note != null && (note.runes.length > 200 || note.contains('\u0000'))) {
      throw ArgumentError('Use a note of at most 200 characters without NUL.');
    }

    final category = await _dao.attachedDatabase.categoryDao.findById(
      entry.categoryId,
    );
    if (category == null || category.type != transactionTypeCode(entry.type)) {
      throw ArgumentError('A matching category is required.');
    }
    if (!category.isActive && previous?.categoryId != category.id) {
      throw ArgumentError('A new category assignment must be active.');
    }
  }

  //domain to database
  TransactionRow _toRow(Transaction entry) => TransactionRow(
    id: entry.id,
    accountId: entry.accountId,
    categoryId: entry.categoryId,
    type: transactionTypeCode(entry.type),
    amount: entry.amount,
    localDate: entry.date.toLocal().toIso8601String().split('T').first,
    note: entry.note,
  );
}
