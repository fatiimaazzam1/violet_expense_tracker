import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/accounts.dart';
import '../tables/transactions.dart';

part 'transaction_dao.g.dart';

// Provides transaction-related queries using the shared AppDatabase.
@DriftAccessor(tables: [Accounts, Transactions])
class TransactionDao extends DatabaseAccessor<AppDatabase>
    with _$TransactionDaoMixin {
  TransactionDao(
    super.attachedDatabase,
  ); //receives the database instance through constructor injection and passes it to the parent.

  // Retrieves a transaction by ID, or null if it does not exist.
  Future<TransactionRow?> findById(String id) => (select(
    transactions,
  )..where((row) => row.id.equals(id))).getSingleOrNull();

  SimpleSelectStatement<$TransactionsTable, TransactionRow> _history() =>
      select(transactions)..orderBy([
        (row) => OrderingTerm.desc(row.localDate),
        (row) => OrderingTerm.asc(row.id),
      ]);

  Future<List<TransactionRow>> getTransactions() => _history().get();

  Stream<List<TransactionRow>> watchTransactions() => _history().watch();

  Future<void> insertTransaction(TransactionRow entry) async {
    await into(transactions).insert(entry);
  }

  Future<int> updateTransaction(TransactionRow entry) =>
      (update(transactions)..where((row) => row.id.equals(entry.id))).write(
        TransactionsCompanion(
          categoryId: Value(entry.categoryId),
          type: Value(entry.type),
          amount: Value(entry.amount),
          localDate: Value(entry.localDate),
          note: Value(entry.note),
        ),
      );

  Future<int> deleteTransaction(String id) =>
      (delete(transactions)..where((row) => row.id.equals(id))).go();

  Future<AccountRow?> findAccount(String id) =>
      (select(accounts)..where((row) => row.id.equals(id))).getSingleOrNull();

  // Calculates exact lifetime income and expense totals for an account.
  Future<({Decimal income, Decimal expense})?> lifetimeTotals(
    String accountId,
  ) async {
    // Uses a LEFT JOIN to include accounts that have no transactions.
    final query = select(accounts).join([
      leftOuterJoin(
        transactions,
        transactions.accountId.equalsExp(accounts.id), //compare 2 columns
      ),
    ])..where(accounts.id.equals(accountId));

    final rows = await query.get();

    if (rows.isEmpty) return null;
    // Initializes exact Decimal accumulators for income and expenses.
    Decimal income = Decimal.zero; //same variable reassigned every iteration
    Decimal expense = Decimal.zero;
    // Extracts each transaction from the joined result,
    // skipping accounts without matching transactions.
    for (final row in rows) {
      final entry = row.readTableOrNull(
        transactions,
      ); //final cause new variable for each iteration

      if (entry == null) continue;

      switch (entry.type) {
        case 'income':
          income += entry.amount; //entry represent the transaction
          break;
        case 'expense':
          expense += entry.amount;
          break;
        default:
          throw FormatException('Unknown transaction type', entry.type);
      }
    }

    return (income: income, expense: expense);
  }
}
// LEFT JOIN distinguishes an existing account with zero
// transactions from a nonexistent account.

//inner join retrieve 0 record if no transaction in te account
//left join retrieve all records with the left table +matching record from right transactions so if no transaction fills missing columns with NULL
