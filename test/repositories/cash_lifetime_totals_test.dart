import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:violet_expense_tracker/database/app_database.dart';
import 'package:violet_expense_tracker/repositories/drift/drift_transaction_repository.dart';
import 'package:violet_expense_tracker/repositories/errors/repository_exception.dart';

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
      await insertCash(db, openingBalance: Decimal.parse('10.00'));
      expect(await repository.getCashLifetimeTotals(), (
        income: Decimal.zero,
        expense: Decimal.zero,
      ));
    });

    test(
      'aggregates income and expenses across dates and inactive categories',
      () async {
        await insertCash(db, openingBalance: Decimal.parse('10.00'));
        await insertMovement(
          db,
          id: 'income',
          type: 'income',
          categoryId: 'salary',
          amount: '5.00',
          date: '2021-01-31',
        );
        expect(await repository.getCashLifetimeTotals(), (
          income: Decimal.parse('5.00'),
          expense: Decimal.zero,
        ));
        await insertCategory(db, id: 'old', name: 'Old', active: false);
        await insertMovement(db, categoryId: 'old');
        await insertMovement(
          db,
          id: 'second',
          amount: '0.75',
          date: '2022-07-10',
        );
        expect(await repository.getCashLifetimeTotals(), (
          income: Decimal.parse('5.00'),
          expense: Decimal.parse('2.00'),
        ));
        await db.customStatement(
          "DELETE FROM transactions WHERE type = 'income'",
        );
        expect(await repository.getCashLifetimeTotals(), (
          income: Decimal.zero,
          expense: Decimal.parse('2.00'),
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
    'aggregates large Decimal values exactly beyond the old cents limit',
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
      await background.customStatement('''
        CREATE TEMP TABLE transactions (
          id TEXT,
          account_id TEXT,
          category_id TEXT,
          type TEXT,
          amount TEXT,
          local_date TEXT,
          note TEXT
        )
      ''');
      final totals = DriftTransactionRepository(background.transactionDao);
      final first = Decimal.parse('92233720368547758.08');
      final second = Decimal.parse('0.01');
      final expected = first + second;
      for (final type in ['income', 'expense']) {
        await background.customStatement('DELETE FROM temp.transactions');
        await background.customStatement(
          "INSERT INTO temp.transactions VALUES ('one', 'cash', '', ?, ?, '2024-01-01', NULL)",
          [type, first.toStringAsFixed(2)],
        );
        expect(await totals.getCashLifetimeTotals(), (
          income: type == 'income' ? first : Decimal.zero,
          expense: type == 'expense' ? first : Decimal.zero,
        ));
        await background.customStatement(
          "INSERT INTO temp.transactions VALUES ('two', 'cash', '', ?, ?, '2024-01-01', NULL)",
          [type, second.toStringAsFixed(2)],
        );
        expect(await totals.getCashLifetimeTotals(), (
          income: type == 'income' ? expected : Decimal.zero,
          expense: type == 'expense' ? expected : Decimal.zero,
        ));
      }
      expect(
        await background
            .customSelect('SELECT count(*) AS row_count FROM main.transactions')
            .getSingle()
            .then((row) => row.read<int>('row_count')),
        0,
      );
      await background.customStatement(
        'ALTER TABLE temp.transactions RENAME COLUMN amount TO wrong_name',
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
