import 'package:decimal/decimal.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:violet_expense_tracker/database/app_database.dart';
import 'package:violet_expense_tracker/domain/models/account.dart';
import 'package:violet_expense_tracker/domain/models/app_settings.dart';
import 'package:violet_expense_tracker/domain/models/transaction_type.dart';
import 'package:violet_expense_tracker/repositories/drift/drift_account_repository.dart';
import 'package:violet_expense_tracker/repositories/drift/drift_category_repository.dart';
import 'package:violet_expense_tracker/repositories/drift/drift_settings_repository.dart';
import 'package:violet_expense_tracker/repositories/drift/drift_transaction_repository.dart';
import 'package:violet_expense_tracker/repositories/drift/row_mappers.dart';
import 'package:violet_expense_tracker/repositories/errors/repository_exception.dart';

import '../database/database_fixtures.dart';

void main() {
  late AppDatabase db;
  late DriftAccountRepository accounts;
  late DriftCategoryRepository categories;
  late DriftTransactionRepository transactions;
  late DriftSettingsRepository settings;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.initialize();
    accounts = DriftAccountRepository(db);
    categories = DriftCategoryRepository(db.categoryDao);
    transactions = DriftTransactionRepository(db.transactionDao);
    settings = DriftSettingsRepository(db);
  });

  test(
    'maps Account and Transaction rows to the approved domain types',
    () async {
      await insertCash(db, openingBalance: Decimal.parse('2.50'));
      await insertMovement(db, note: 'Lunch');
      final cash = (await accounts.findCash())!;
      expect(cash.id, 'cash');
      expect(cash.name, 'Cash');
      expect(cash.type, AccountType.cash);
      expect(cash.openingBalance, Decimal.parse('2.50'));

      final movement = (await transactions.findById('movement'))!;
      expect(movement.id, 'movement');
      expect(movement.accountId, cash.id);
      expect(movement.categoryId, 'food');
      expect(movement.type, TransactionType.expense);
      expect(movement.amount, Decimal.parse('1.25'));
      expect(movement.date, DateTime(2024, 2, 29));
      expect(movement.date.isUtc, isFalse);
      expect(movement.note, 'Lunch');
    },
  );

  test(
    'finds inactive names with the same normalized key and matching type',
    () async {
      await insertCategory(db, id: 'old', name: 'École', active: false);
      final seeded = await categories.findByName(
        TransactionType.income,
        ' Salary ',
      );
      expect(seeded?.id, 'salary');
      expect(seeded?.isActive, isTrue);
      expect(seeded?.isDefault, isTrue);
      final found = await categories.findByName(
        TransactionType.expense,
        ' éCOLE ',
      );
      expect(found?.id, 'old');
      expect(found?.name, 'École');
      expect(found?.type, TransactionType.expense);
      expect(found?.iconKey, 'tag');
      expect(found?.isActive, isFalse);
      expect(found?.isDefault, isFalse);
      expect(
        await categories.findByName(TransactionType.income, 'école'),
        isNull,
      );
    },
  );

  test('maps Settings defaults and exact persisted rate', () async {
    final defaults = await settings.getSettings();
    expect(defaults.theme, ThemePreference.light);
    expect(defaults.reportingCurrency, ReportingCurrency.usd);
    expect(defaults.lbpPerUsd, isNull);
    expect(defaults.onboardingCompleted, isFalse);

    await db.customStatement(
      "UPDATE settings SET theme = 'dark', reporting_currency = 'lbp', "
      "lbp_per_usd = '89500.50', onboarding_completed = 1",
    );
    final saved = await settings.getSettings();
    expect(saved.theme, ThemePreference.dark);
    expect(saved.reportingCurrency, ReportingCurrency.lbp);
    expect(saved.lbpPerUsd, Decimal.parse('89500.50'));
    expect(saved.onboardingCompleted, isTrue);
  });

  test(
    'reports a persisted domain argument error with its cause and stack',
    () async {
      await insertCash(db);
      // SQLite trim removes spaces, while Account also rejects tabs.
      await db.customStatement('UPDATE accounts SET name = char(9)');
      try {
        await accounts.findCash();
        fail('Expected invalid persisted account data');
      } on RepositoryException catch (error, stackTrace) {
        expect(error.kind, RepositoryFailureKind.invalidData);
        expect(error.operation, 'findCash');
        final cause = error.cause as ArgumentError;
        expect(cause.name, 'name');
        expect(stackTrace.toString(), contains('account.dart'));
        expect(stackTrace.toString(), cause.stackTrace.toString());
      }
    },
  );

  test(
    'reports persisted amount ranges and enum formats as invalid data',
    () async {
      await insertCash(db);
      await insertMovement(db);
      // Simulate damaged data on this isolated test connection only.
      await db.customStatement('PRAGMA ignore_check_constraints = ON');
      try {
        await db.customStatement("UPDATE transactions SET amount = '0.00'");
        await db.customStatement("UPDATE settings SET theme = 'unknown'");
      } finally {
        await db.customStatement('PRAGMA ignore_check_constraints = OFF');
      }
      await expectLater(
        transactions.findById('movement'),
        throwsA(
          isA<RepositoryException>()
              .having(
                (error) => error.kind,
                'kind',
                RepositoryFailureKind.invalidData,
              )
              .having((error) => error.cause, 'cause', isA<RangeError>()),
        ),
      );
      await expectLater(
        settings.getSettings(),
        throwsA(
          isA<RepositoryException>()
              .having(
                (error) => error.kind,
                'kind',
                RepositoryFailureKind.invalidData,
              )
              .having((error) => error.cause, 'cause', isA<FormatException>()),
        ),
      );
    },
  );

  test('preserves invalid caller input outside row mapping', () async {
    await expectLater(
      categories.findByName(TransactionType.expense, '   '),
      throwsArgumentError,
    );
  });

  test('propagates unexpected mapping errors without translating them', () {
    final failure = StateError('Unexpected mapper failure');
    expect(
      () => mapPersistedRow('mapRow', () => throw failure),
      throwsA(same(failure)),
    );
  });

  test(
    'distinguishes missing rows, missing Settings and SQL failure',
    () async {
      expect(await accounts.findCash(), isNull);
      expect(await categories.findById('missing'), isNull);
      expect(await transactions.findById('missing'), isNull);
      await db.delete(db.settings).go();
      await expectLater(
        settings.getSettings(),
        throwsA(
          isA<RepositoryException>().having(
            (error) => error.kind,
            'kind',
            RepositoryFailureKind.invalidData,
          ),
        ),
      );
      await db.customStatement('DROP TABLE transactions');
      await expectLater(
        transactions.findById('missing'),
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
    },
  );
}
