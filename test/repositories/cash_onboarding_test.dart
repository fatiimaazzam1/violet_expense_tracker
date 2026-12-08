import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:violet_expense_tracker/database/app_database.dart';
import 'package:violet_expense_tracker/domain/money/usd_amount.dart';
import 'package:violet_expense_tracker/repositories/drift/drift_account_repository.dart';
import 'package:violet_expense_tracker/repositories/errors/repository_exception.dart';

import '../database/database_fixtures.dart';

void main() {
  late AppDatabase db;
  late DriftAccountRepository repository;

  final invalidData = isA<RepositoryException>()
      .having(
        (failure) => failure.kind,
        'kind',
        RepositoryFailureKind.invalidData,
      )
      .having((failure) => failure.cause, 'cause', isA<FormatException>());

  group('in-memory setup', () {
    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.initialize();
      repository = DriftAccountRepository(db);
    });

    test(
      'fresh setup accepts confirmed zero and writes no movements',
      () async {
        expect(await repository.readInitializedCash(), isNull);
        expect(await repository.findCash(), isNull);
        expect(
          (await db.select(db.settings).getSingle()).onboardingCompleted,
          isFalse,
        );

        final cash = await repository.initializeCash(Decimal.zero);
        expect((cash.id, cash.openingBalance), ('cash', Decimal.zero));
        expect(
          (await repository.readInitializedCash())?.openingBalance,
          Decimal.zero,
        );
        expect(
          (await db.select(db.settings).getSingle()).onboardingCompleted,
          isTrue,
        );
        expect(await db.select(db.transactions).get(), isEmpty);
      },
    );

    test('validates limits and updates only the onboarding preference', () async {
      final max = UsdAmount.maxAmount;
      await expectLater(
        repository.initializeCash(Decimal.parse('-0.01')),
        throwsRangeError,
      );
      await expectLater(
        repository.initializeCash(max + Decimal.parse('0.01')),
        throwsRangeError,
      );
      expect(await repository.readInitializedCash(), isNull);

      await db.customStatement(
        "UPDATE settings SET theme = 'dark', reporting_currency = 'lbp', lbp_per_usd = '89500.50'",
      );
      expect((await repository.initializeCash(max)).openingBalance, max);
      expect(
        (await repository.initializeCash(Decimal.parse('0.01'))).openingBalance,
        max,
      );
      final settings = await db.select(db.settings).getSingle();
      expect(
        (settings.theme, settings.reportingCurrency, settings.lbpPerUsd),
        ('dark', 'lbp', Decimal.parse('89500.50')),
      );
      expect(await db.select(db.accounts).get(), hasLength(1));
      expect(await db.select(db.transactions).get(), isEmpty);
    });

    test(
      'overlapping confirmations return the same persisted account',
      () async {
        final accounts = await Future.wait([
          repository.initializeCash(Decimal.parse('12.34')),
          repository.initializeCash(Decimal.parse('56.78')),
        ]);
        final saved = (await db.select(db.accounts).getSingle()).openingBalance;
        expect(saved, anyOf(Decimal.parse('12.34'), Decimal.parse('56.78')));
        expect(accounts.map((account) => account.openingBalance), [
          saved,
          saved,
        ]);
      },
    );

    test('Cash without completion is rejected and preserved', () async {
      await insertCash(db, openingBalance: Decimal.parse('12.34'));
      await expectLater(repository.readInitializedCash(), throwsA(invalidData));
      await expectLater(
        repository.initializeCash(Decimal.parse('5.00')),
        throwsA(invalidData),
      );
      expect(
        (await repository.findCash())?.openingBalance,
        Decimal.parse('12.34'),
      );
      expect(
        (await db.select(db.settings).getSingle()).onboardingCompleted,
        isFalse,
      );
    });

    test(
      'completion without Cash is rejected without inserting an account',
      () async {
        await db.customStatement(
          'UPDATE settings SET onboarding_completed = 1',
        );
        await expectLater(
          repository.readInitializedCash(),
          throwsA(invalidData),
        );
        await expectLater(
          repository.initializeCash(Decimal.parse('5.00')),
          throwsA(invalidData),
        );
        expect(await repository.findCash(), isNull);
        expect(
          (await db.select(db.settings).getSingle()).onboardingCompleted,
          isTrue,
        );
      },
    );

    test('a corrupt completion flag cannot look like first use', () async {
      await db.customStatement('PRAGMA ignore_check_constraints = ON');
      try {
        await db.customStatement(
          'UPDATE settings SET onboarding_completed = 2',
        );
      } finally {
        await db.customStatement('PRAGMA ignore_check_constraints = OFF');
      }
      await expectLater(repository.readInitializedCash(), throwsA(invalidData));
      await expectLater(
        repository.initializeCash(Decimal.parse('5.00')),
        throwsA(invalidData),
      );
      expect(await repository.findCash(), isNull);
    });

    test(
      'a failed flag write rolls back Cash and preserves the SQL cause',
      () async {
        await db.customStatement('''
      CREATE TRIGGER fail_completion BEFORE UPDATE OF onboarding_completed ON settings
      BEGIN SELECT RAISE(ABORT, 'Forced completion failure'); END
    ''');
        try {
          await repository.initializeCash(Decimal.parse('12.34'));
          fail('Expected the completion write to fail');
        } on RepositoryException catch (failure, stackTrace) {
          expect(failure.operation, 'initializeCash');
          expect(failure.kind, RepositoryFailureKind.storage);
          expect(failure.cause, isA<SqliteException>());
          expect(stackTrace.toString(), contains('sqlite3'));
        }
        expect(await repository.findCash(), isNull);
        expect(await repository.readInitializedCash(), isNull);

        await db.customStatement('DROP TRIGGER fail_completion');
        expect(
          (await repository.initializeCash(
            Decimal.parse('12.34'),
          )).openingBalance,
          Decimal.parse('12.34'),
        );
        expect(
          (await repository.initializeCash(Decimal.zero)).openingBalance,
          Decimal.parse('12.34'),
        );
      },
    );

    test('an ignored flag update also rolls back the Cash insert', () async {
      await db.customStatement('''
      CREATE TRIGGER ignore_completion BEFORE UPDATE OF onboarding_completed ON settings
      BEGIN SELECT RAISE(IGNORE); END
    ''');
      await expectLater(
        repository.initializeCash(Decimal.parse('5.00')),
        throwsA(
          isA<RepositoryException>()
              .having(
                (failure) => failure.kind,
                'kind',
                RepositoryFailureKind.storage,
              )
              .having((failure) => failure.cause, 'cause', isA<StateError>()),
        ),
      );
      expect(await repository.readInitializedCash(), isNull);
    });
  });

  test(
    'a missing Settings row on reopen is an error and stays missing',
    () async {
      final file = await _temporaryDatabaseFile();
      final writer = AppDatabase(NativeDatabase(file));
      try {
        await writer.initialize();
        await writer.delete(writer.settings).go();
      } finally {
        await writer.close();
      }

      final reader = AppDatabase(NativeDatabase(file));
      addTearDown(reader.close);
      await reader.initialize();
      final reopened = DriftAccountRepository(reader);
      await expectLater(reopened.readInitializedCash(), throwsA(invalidData));
      await expectLater(
        reopened.initializeCash(Decimal.parse('0.50')),
        throwsA(invalidData),
      );
      expect(await reader.select(reader.settings).get(), isEmpty);
      expect(await reopened.findCash(), isNull);
    },
  );

  test('the committed opening amount and flag survive a file reopen', () async {
    final file = await _temporaryDatabaseFile();
    final writer = AppDatabase(NativeDatabase(file));
    try {
      await writer.initialize();
      await DriftAccountRepository(
        writer,
      ).initializeCash(Decimal.parse('12.34'));
    } finally {
      await writer.close();
    }

    final reader = AppDatabase(NativeDatabase(file));
    addTearDown(reader.close);
    await reader.initialize();
    final reopened = DriftAccountRepository(reader);
    expect(
      (await reopened.readInitializedCash())?.openingBalance,
      Decimal.parse('12.34'),
    );
    expect(
      (await reopened.initializeCash(Decimal.zero)).openingBalance,
      Decimal.parse('12.34'),
    );
    expect(await reader.select(reader.accounts).get(), hasLength(1));
    expect(await reader.select(reader.transactions).get(), isEmpty);
  });
}

Future<File> _temporaryDatabaseFile() async {
  final directory = await Directory.systemTemp.createTemp('violet-cash-');
  addTearDown(() => directory.delete(recursive: true));
  return File('${directory.path}${Platform.pathSeparator}cash.sqlite');
}
