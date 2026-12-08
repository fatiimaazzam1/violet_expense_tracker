import 'package:decimal/decimal.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:violet_expense_tracker/database/app_database.dart';
import 'package:violet_expense_tracker/domain/models/transaction_type.dart';
import 'package:violet_expense_tracker/domain/money/usd_amount.dart';

import 'database_fixtures.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.initialize();
  });

  final sqliteFailure = throwsA(isA<SqliteException>());

  test('creates the four v1 tables with foreign keys enabled', () async {
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    final foreignKeys = await db
        .customSelect('PRAGMA foreign_keys')
        .getSingle();
    final tables = await db
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
        .get();
    expect(version.read<int>('user_version'), 1);
    expect(foreignKeys.read<int>('foreign_keys'), 1);
    expect(
      tables.map((row) => row.read<String>('name')),
      unorderedEquals(['accounts', 'categories', 'transactions', 'settings']),
    );
    expect(await db.select(db.accounts).get(), isEmpty);
  });

  test(
    'requires matched parents and preserves inactive category links',
    () async {
      await expectLater(insertMovement(db), sqliteFailure);
      await insertCash(db);
      await expectLater(
        insertMovement(db, categoryId: 'missing'),
        sqliteFailure,
      );
      await expectLater(
        insertMovement(db, categoryId: 'salary'),
        sqliteFailure,
      );
      await expectLater(insertMovement(db, type: 'unknown'), sqliteFailure);
      await insertCategory(db, id: 'old', name: 'Old', active: false);
      await insertMovement(db, categoryId: 'old');

      await expectLater(
        db.customStatement("DELETE FROM categories WHERE id = 'old'"),
        sqliteFailure,
      );
      await expectLater(
        db.customStatement(
          "UPDATE categories SET type = 'income' WHERE id = 'old'",
        ),
        sqliteFailure,
      );
      await expectLater(
        db.customStatement("DELETE FROM accounts WHERE id = 'cash'"),
        sqliteFailure,
      );
      await expectLater(
        db.customStatement(
          "UPDATE categories SET is_active = 0 WHERE id = 'food'",
        ),
        sqliteFailure,
      );
      final saved = await db.select(db.transactions).getSingle();
      expect(saved.categoryId, 'old');
      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    },
  );

  test(
    'enforces normalized name uniqueness across active and inactive rows',
    () async {
      await insertCategory(db, id: 'old', name: '  École  ', active: false);
      await expectLater(
        insertCategory(db, id: 'new', name: 'éCOLE'),
        sqliteFailure,
      );
      await insertCategory(
        db,
        id: 'income-school',
        name: 'ÉCOLE',
        type: TransactionType.income,
      );
      expect((await db.categoryDao.findById('old'))?.name, 'École');
      expect((await db.categoryDao.findById('old'))?.nameKey, 'école');
      expect((await db.categoryDao.findById('old'))?.isActive, isFalse);
    },
  );

  test(
    'enforces Cash identity, USD text format and individual bounds',
    () async {
      final max = UsdAmount.maxAmount;
      await expectLater(
        insertCash(db, openingBalance: Decimal.parse('-0.01')),
        sqliteFailure,
      );
      await expectLater(
        insertCash(db, openingBalance: max + Decimal.parse('0.01')),
        sqliteFailure,
      );
      await expectLater(
        db.customStatement(
          "INSERT INTO accounts VALUES ('other', 'Cash', 'cash', '0.00')",
        ),
        sqliteFailure,
      );
      await expectLater(
        db.customStatement(
          "INSERT INTO accounts VALUES ('cash', 'Cash', 'cash', '0.5')",
        ),
        sqliteFailure,
      );
      await insertCash(db, openingBalance: max);
      await expectLater(insertCash(db), sqliteFailure);
      for (final amount in ['0.00', '-0.01', '1000000000.00', '2.500']) {
        await expectLater(insertMovement(db, amount: amount), sqliteFailure);
      }
      await insertMovement(db, amount: '0.01');
      await insertMovement(db, id: 'max', amount: '999999999.99');
      expect((await db.select(db.transactions).get()).length, 2);
    },
  );

  test(
    'rejects malformed and impossible dates including NULL validation',
    () async {
      await insertCash(db);
      for (final date in [
        '',
        'not-a-date',
        '2024-2-29',
        '2024-02-29T00:00:00',
        '2023-02-29',
        '2024-02-30',
        '2024-04-31',
        '2024-00-01',
        '2024-13-01',
      ]) {
        await expectLater(
          insertMovement(db, date: date),
          sqliteFailure,
          reason: date,
        );
      }
      await insertMovement(db);
      expect(
        (await db.select(db.transactions).getSingle()).localDate,
        '2024-02-29',
      );
    },
  );

  test('supports optional notes and enforces their limit', () async {
    await insertCash(db);
    await expectLater(insertMovement(db, note: 'a' * 201), sqliteFailure);
    await insertMovement(db, id: 'with-note', note: 'a' * 200);
    await insertMovement(db);
    expect((await db.transactionDao.findById('with-note'))?.note?.length, 200);
    expect((await db.transactionDao.findById('movement'))?.note, isNull);
  });

  test(
    'Settings guards singleton, enum, decimal rate and onboarding flag',
    () async {
      for (final statement in [
        'INSERT INTO settings (id) VALUES (2)',
        "UPDATE settings SET theme = 'system'",
        "UPDATE settings SET reporting_currency = 'eur'",
        "UPDATE settings SET reporting_currency = 'lbp'",
        "UPDATE settings SET lbp_per_usd = '0.00'",
        "UPDATE settings SET lbp_per_usd = '89500.555'",
        'UPDATE settings SET onboarding_completed = 2',
      ]) {
        await expectLater(db.customStatement(statement), sqliteFailure);
      }
      expect(
        (await db.select(db.settings).getSingle()).reportingCurrency,
        'usd',
      );
    },
  );
}
