import 'package:decimal/decimal.dart';
import 'package:violet_expense_tracker/domain/models/transaction.dart';
import 'package:violet_expense_tracker/repositories/contracts/transaction_repository.dart';
import 'package:violet_expense_tracker/repositories/errors/repository_exception.dart';

class FakeTransactionRepository implements TransactionRepository {
  FakeTransactionRepository({required this.failFirstRead});

  final bool failFirstRead;
  int _readCount = 0;

  @override
  Future<Transaction?> findById(String id) async => null;

  @override
  Future<List<Transaction>> getTransactions() async => const [];

  @override
  Stream<List<Transaction>> watchTransactions() =>
      Stream.multi((listener) => listener.add(const []));

  // Balance and shell tests should fail if they unexpectedly attempt a write.
  @override
  Future<TransactionWriteResult> addTransaction(Transaction transaction) =>
      throw UnsupportedError('Unexpected transaction add.');

  @override
  Future<TransactionWriteResult> updateTransaction(Transaction transaction) =>
      throw UnsupportedError('Unexpected transaction edit.');

  @override
  Future<TransactionWriteResult> deleteTransaction(String id) =>
      throw UnsupportedError('Unexpected transaction deletion.');

  @override
  Future<TransactionWriteResult> confirmTransaction(
    TransactionConfirmationRequired confirmation,
  ) => throw UnsupportedError('Unexpected transaction confirmation.');

  @override
  Future<CashLifetimeTotals?> getCashLifetimeTotals() async {
    _readCount++;

    if (failFirstRead && _readCount == 1) {
      throw const RepositoryException(
        operation: 'getCashLifetimeTotals',
        kind: RepositoryFailureKind.storage,
        cause: 'Simulated database failure',
      );
    }

    return (income: Decimal.parse('10.25'), expense: Decimal.parse('2.50'));
  }
}
