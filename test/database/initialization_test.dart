import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:violet_expense_tracker/database/app_database.dart';

import 'database_fixtures.dart';

void main() {
  test(
    'seeds nine stable categories and defaults once, then retries safely',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.initialize();
      await db.initialize();

      final categories = await db.select(db.categories).get();
      expect(
        categories.map((row) => (row.id, row.name, row.type, row.iconKey)),
        unorderedEquals([
          ('food', 'Food', 'expense', 'food'),
          ('transport', 'Transport', 'expense', 'transport'),
          ('bills', 'Bills', 'expense', 'bills'),
          ('shopping', 'Shopping', 'expense', 'shopping'),
          ('salary', 'Salary', 'income', 'wallet'),
          ('freelance', 'Freelance', 'income', 'wallet'),
          ('sales', 'Sales', 'income', 'tag'),
          ('gift', 'Gift', 'income', 'tag'),
          ('other_income', 'Other', 'income', 'category'),
        ]),
      );
      expect(categories.every((row) => row.isDefault && row.isActive), isTrue);
      final settings = await db.select(db.settings).getSingle();
      expect(settings.theme, 'light');
      expect(settings.reportingCurrency, 'usd');
      expect(settings.lbpPerUsd, isNull);
      expect(settings.onboardingCompleted, isFalse);
    },
  );

  test(
    'a real seed conflict rolls back earlier inserts and supports retry',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await insertCategory(db, id: 'collision', name: 'Shopping');

      await expectLater(db.initialize(), throwsA(isA<SqliteException>()));
      expect((await db.select(db.categories).get()).map((row) => row.id), [
        'collision',
      ]);
      final settings = await db.select(db.settings).getSingle();
      expect(settings.onboardingCompleted, isFalse);

      await db.delete(db.categories).go();
      await db.initialize();
      expect(await db.select(db.categories).get(), hasLength(9));
      expect(await db.select(db.settings).get(), hasLength(1));
    },
  );

  test(
    'file-backed database restores saved records and foreign keys on reopen',
    () async {
      final directory = await Directory.systemTemp.createTemp('violet-drift-');
      addTearDown(() => directory.delete(recursive: true));
      final file = File(
        '${directory.path}${Platform.pathSeparator}test.sqlite',
      );
      final writer = AppDatabase(NativeDatabase(file));
      try {
        await writer.initialize();
        await insertCash(writer, openingBalance: Decimal.parse('2.50'));
        await insertCategory(writer, id: 'books', name: 'Books', active: false);
        await insertMovement(writer, categoryId: 'books', note: 'A paper copy');
        await writer.customStatement(
          "UPDATE settings SET theme = 'dark', reporting_currency = 'lbp', "
          "lbp_per_usd = '89500.50', onboarding_completed = 1",
        );
      } finally {
        await writer.close();
      }

      final reader = AppDatabase(NativeDatabase(file));
      addTearDown(reader.close);
      await reader.initialize();
      expect(await reader.select(reader.categories).get(), hasLength(10));
      expect(
        (await reader.select(reader.accounts).getSingle()).openingBalance,
        Decimal.parse('2.50'),
      );
      expect((await reader.categoryDao.findById('books'))?.isActive, isFalse);
      expect(
        (await reader.transactionDao.findById('movement'))?.note,
        'A paper copy',
      );
      final settings = await reader.select(reader.settings).getSingle();
      expect(settings.theme, 'dark');
      expect(settings.reportingCurrency, 'lbp');
      expect(settings.lbpPerUsd, Decimal.parse('89500.50'));
      expect(settings.onboardingCompleted, isTrue);
      expect(
        (await reader.customSelect('PRAGMA foreign_keys').getSingle())
            .read<int>('foreign_keys'),
        1,
      );
      await expectLater(
        insertMovement(reader, id: 'orphan', categoryId: 'missing'),
        throwsA(isA<SqliteException>()),
      );
    },
  );
}
