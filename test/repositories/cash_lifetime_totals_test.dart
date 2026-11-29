import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:violet_expense_tracker/database/app_database.dart';
import 'package:violet_expense_tracker/repositories/drift/drift_transaction_repository.dart';
import 'package:violet_expense_tracker/repositories/repository_exception.dart';

import '../database/database_fixtures.dart';

void main() {
  group('In-memory database', () {
    late AppDatabase db;
    late DriftTransactionRepository repository;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.initialize();
      repository = DriftTransactionRepository(db.transactionDao);
    });

    test('distinguishes absent Cash from empty movements', () async {
      expect(await repository.getCashLifetimeTotals(), isNull);
      await insertCash(db, openingBalanceCents: 1000);
      expect(await repository.getCashLifetimeTotals(), (
        incomeCents: 0,
        expenseCents: 0,
      ));
    });

    test(
      'aggregates income and expenses across dates and inactive categories',
      () async {
        await insertCash(db, openingBalanceCents: 1000);
        await insertMovement(
          db,
          id: 'income',
          type: 'income',
          categoryId: 'salary',
          amount: 500,
          date: '2021-01-31',
        );
        expect(await repository.getCashLifetimeTotals(), (
          incomeCents: 500,
          expenseCents: 0,
        ));
        await insertCategory(db, id: 'old', name: 'Old', active: false);
        await insertMovement(db, categoryId: 'old');
        await insertMovement(db, id: 'second', amount: 75, date: '2022-07-10');
        expect(await repository.getCashLifetimeTotals(), (
          incomeCents: 500,
          expenseCents: 200,
        ));
        await db.customStatement(
          "DELETE FROM transactions WHERE type = 'income'",
        );
        expect(await repository.getCashLifetimeTotals(), (
          incomeCents: 0,
          expenseCents: 200,
        ));
      },
    );

    test('translates unrelated SQLite errors as storage failures', () async {
      await insertCash(db);
      await db.customStatement('DROP TABLE transactions');
      await expectLater(
        repository.getCashLifetimeTotals(),
        throwsA(
          isA<RepositoryException>()
              .having(
                (error) => error.kind,
                'kind',
                RepositoryFailureKind.storage,
              )
              .having((error) => error.cause, 'cause', isA<SqliteException>()),
        ),
      );
    });
  });

  test(
    'returns the signed 64-bit maximum, then rejects overflow in either sum',
    () async {
      final directory = await Directory.systemTemp.createTemp('violet-sum-');
      addTearDown(() => directory.delete(recursive: true));
      final file = File(
        '${directory.path}${Platform.pathSeparator}test.sqlite',
      );
      final background = AppDatabase(NativeDatabase.createInBackground(file));
      addTearDown(background.close);
      await background.initialize();
      await insertCash(background);

      // Shadow the real table on this test connection only. The same production
      // query reads these synthetic values without relaxing the real constraints.
      await background.customStatement(
        'CREATE TEMP TABLE transactions (account_id TEXT, type TEXT, amount_cents INTEGER)',
      );
      final totals = DriftTransactionRepository(background.transactionDao);
      const max = 9223372036854775807;
      for (final type in ['income', 'expense']) {
        await background.customStatement('DELETE FROM temp.transactions');
        await background.customStatement(
          "INSERT INTO temp.transactions VALUES ('cash', ?, ?)",
          [type, max],
        );
        expect(await totals.getCashLifetimeTotals(), (
          incomeCents: type == 'income' ? max : 0,
          expenseCents: type == 'expense' ? max : 0,
        ));
        await background.customStatement(
          "INSERT INTO temp.transactions VALUES ('cash', ?, 1)",
          [type],
        );
        await expectLater(
          totals.getCashLifetimeTotals(),
          throwsA(
            isA<RepositoryException>().having(
              (error) => error.kind,
              'kind',
              RepositoryFailureKind.aggregateOverflow,
            ),
          ),
        );
      }
      expect(
        await background
            .customSelect('SELECT count(*) AS row_count FROM main.transactions')
            .getSingle()
            .then((row) => row.read<int>('row_count')),
        0,
      );
      await background.customStatement(
        'ALTER TABLE temp.transactions RENAME COLUMN amount_cents TO wrong_name',
      );
      await expectLater(
        totals.getCashLifetimeTotals(),
        throwsA(
          isA<RepositoryException>().having(
            (error) => error.kind,
            'kind',
            RepositoryFailureKind.storage,
          ),
        ),
      );
    },
  );
}
