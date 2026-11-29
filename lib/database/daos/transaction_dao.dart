import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/accounts.dart';
import '../tables/categories.dart';

part 'transaction_dao.g.dart';

@DriftAccessor(tables: [Accounts, Transactions])
class TransactionDao extends DatabaseAccessor<AppDatabase>
    with _$TransactionDaoMixin {
  TransactionDao(super.attachedDatabase);

  Future<TransactionRow?> findById(String id) => (select(
    transactions,
  )..where((row) => row.id.equals(id))).getSingleOrNull();

  Selectable<({int incomeCents, int expenseCents})> lifetimeTotals(
    String accountId,
  ) =>
      customSelect(
        '''
SELECT
    COALESCE(SUM(CASE WHEN t.type = 'income'
                      THEN t.amount_cents END), 0) AS income_cents,
    COALESCE(SUM(CASE WHEN t.type = 'expense'
                      THEN t.amount_cents END), 0) AS expense_cents
FROM accounts AS a
LEFT JOIN transactions AS t ON t.account_id = a.id
WHERE a.id = ?
GROUP BY a.id
''',
        variables: [Variable.withString(accountId)],
        readsFrom: {accounts, transactions},
      ).map(
        (row) => (
          incomeCents: row.read<int>('income_cents'),
          expenseCents: row.read<int>('expense_cents'),
        ),
      );
}
