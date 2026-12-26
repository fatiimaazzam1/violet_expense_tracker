import 'package:decimal/decimal.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:violet_expense_tracker/database/app_database.dart';
import 'package:violet_expense_tracker/domain/models/transaction.dart';
import 'package:violet_expense_tracker/domain/models/transaction_type.dart';
import 'package:violet_expense_tracker/repositories/contracts/transaction_repository.dart';
import 'package:violet_expense_tracker/repositories/drift/drift_transaction_repository.dart';
import 'package:violet_expense_tracker/repositories/errors/repository_exception.dart';

import '../database/database_fixtures.dart';

void main() {
  late AppDatabase db;
  late TransactionRepository repository;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.initialize();
    repository = DriftTransactionRepository(db.transactionDao);
  });

  Transaction entry({
    String id = 'a',
    String account = 'cash',
    String? category,
    TransactionType type = TransactionType.expense,
    String amount = '10.25',
    DateTime? date,
    String? note,
  }) => Transaction(
    id: id,
    accountId: account,
    categoryId:
        category ?? (type == TransactionType.expense ? 'food' : 'salary'),
    type: type,
    amount: Decimal.parse(amount),
    date: date ?? DateTime(2024, 2, 29, 18),
    note: note,
  );

  Future<TransactionConfirmationRequired> pending(
    Future<TransactionWriteResult> request,
  ) async {
    final result = await request;
    expect(result, isA<TransactionConfirmationRequired>());
    return result as TransactionConfirmationRequired;
  }

  test(
    'first expense at zero can be abandoned or confirmed exactly once',
    () async {
      await insertCash(db);
      final expense = entry();
      final preview = await pending(repository.addTransaction(expense));
      expect(preview.needsDeficitWarning, isTrue);
      expect(preview.current, Decimal.zero);
      expect(preview.projected, -expense.amount);
      expect(await repository.getTransactions(), isEmpty);
      expect((await repository.getCashLifetimeTotals())!.expense, Decimal.zero);

      expect(
        await repository.confirmTransaction(preview),
        isA<TransactionSaved>(),
      );
      await expectLater(
        repository.confirmTransaction(preview),
        throwsArgumentError,
      );
      expect((await repository.findById('a'))!.amount, expense.amount);
      expect(
        await repository.addTransaction(
          entry(id: 'b', type: TransactionType.income, amount: '200'),
        ),
        isA<TransactionSaved>(),
      );
      expect(await repository.getCashLifetimeTotals(), (
        income: Decimal.fromInt(200),
        expense: expense.amount,
      ));
    },
  );

  test(
    'history maps local days, exact amounts and cleared notes after editing',
    () async {
      await insertCash(db);
      await repository.addTransaction(
        entry(
          type: TransactionType.income,
          amount: '999999999.99',
          note: '💜' * 200,
        ),
      );
      final saved = (await repository.findById('a'))!;
      expect(saved.date, DateTime(2024, 2, 29));
      expect(saved.amount, Decimal.parse('999999999.99'));
      expect(saved.note, '💜' * 200);
      await repository.addTransaction(
        entry(id: 'b', amount: '0.01', date: DateTime(2020)),
      );
      expect(
        await repository.updateTransaction(
          entry(
            type: TransactionType.income,
            amount: '0.01',
            date: DateTime(2019),
          ),
        ),
        isA<TransactionSaved>(),
      );
      final history = await repository.getTransactions();
      expect(history.map((e) => e.id), ['b', 'a']);
      expect(history.last.accountId, 'cash');
      expect(history.last.note, isNull);
      expect((await repository.watchTransactions().first).map((e) => e.id), [
        'b',
        'a',
      ]);
      expect(await repository.getCashLifetimeTotals(), (
        income: Decimal.parse('0.01'),
        expense: Decimal.parse('0.01'),
      ));
    },
  );

  test(
    'type change removes the persisted effect and applies the replacement once',
    () async {
      await insertCash(db, openingBalance: Decimal.fromInt(2));
      await repository.addTransaction(entry(type: TransactionType.income));
      await expectLater(
        repository.updateTransaction(entry(category: 'salary')),
        throwsArgumentError,
      );
      final edit = await pending(
        repository.updateTransaction(entry(amount: '3')),
      );
      expect(edit.current, Decimal.parse('12.25'));
      expect(edit.projected, Decimal.fromInt(-1));
      expect((await repository.findById('a'))!.type, TransactionType.income);
      await repository.confirmTransaction(edit);
      final saved = (await repository.findById('a'))!;
      expect(saved.type, TransactionType.expense);
      expect(saved.categoryId, 'food');
      expect(saved.accountId, 'cash');
      expect(await repository.getTransactions(), hasLength(1));
    },
  );

  test(
    'neutral and improving edits in deficit save immediately, worsening needs approval',
    () async {
      await insertCash(db);
      await insertMovement(db, id: 'a', amount: '10.25');
      expect(
        await repository.updateTransaction(entry(note: 'Lunch')),
        isA<TransactionSaved>(),
      );
      expect(
        await repository.updateTransaction(entry(amount: '5')),
        isA<TransactionSaved>(),
      );
      final edit = await pending(
        repository.updateTransaction(entry(amount: '6')),
      );
      expect(edit.current, Decimal.fromInt(-5));
      expect(edit.projected, Decimal.fromInt(-6));
      expect((await repository.findById('a'))!.amount, Decimal.fromInt(5));
    },
  );

  test(
    'ordinary delete also waits for confirmation and affects only its target',
    () async {
      await insertCash(db);
      await insertMovement(db, id: 'a');
      await insertMovement(db, id: 'b');
      final deletion = await pending(repository.deleteTransaction('a'));
      expect(deletion.needsDeficitWarning, isFalse);
      expect(await repository.findById('a'), isNotNull);
      expect(
        await repository.confirmTransaction(deletion),
        isA<TransactionSaved>(),
      );
      expect(await repository.findById('a'), isNull);
      expect(await repository.findById('b'), isNotNull);
      await expectLater(
        repository.confirmTransaction(deletion),
        throwsArgumentError,
      );
    },
  );

  test(
    'deleting income that covers expenses warns and permits a deficit',
    () async {
      await insertCash(db);
      await repository.addTransaction(entry(type: TransactionType.income));
      await repository.addTransaction(entry(id: 'b', amount: '10'));
      final deletion = await pending(repository.deleteTransaction('a'));
      expect(deletion.current, Decimal.parse('0.25'));
      expect(deletion.projected, Decimal.fromInt(-10));
      expect(deletion.needsDeficitWarning, isTrue);
      await repository.confirmTransaction(deletion);
      expect((await repository.getCashLifetimeTotals())!.income, Decimal.zero);
    },
  );

  test('changed Cash requires renewed approval before an add', () async {
    await insertCash(db);
    final preview = await pending(repository.addTransaction(entry()));
    await repository.addTransaction(
      entry(id: 'b', type: TransactionType.income, amount: '1'),
    );
    final revised = await pending(repository.confirmTransaction(preview));
    expect(revised.current, Decimal.one);
    expect(revised.projected, Decimal.parse('-9.25'));
    expect(await repository.findById('a'), isNull);
    await repository.confirmTransaction(revised);
    expect(await repository.getTransactions(), hasLength(2));
  });

  test(
    'a changed target requires renewed approval even at identical totals',
    () async {
      await insertCash(db);
      await insertMovement(db, id: 'a');
      final preview = await pending(repository.deleteTransaction('a'));
      await repository.updateTransaction(
        entry(amount: '1.25', note: 'Correction'),
      );
      final revised = await pending(repository.confirmTransaction(preview));
      expect(revised.previous!.note, 'Correction');
      expect((await repository.findById('a'))!.note, 'Correction');
      await repository.confirmTransaction(revised);
      expect(await repository.findById('a'), isNull);
    },
  );

  test(
    'concurrent confirmations cannot spend the same balance twice without reapproval',
    () async {
      await insertCash(db);
      final first = await pending(repository.addTransaction(entry()));
      final second = await pending(repository.addTransaction(entry(id: 'b')));
      final results = await Future.wait([
        repository.confirmTransaction(first),
        repository.confirmTransaction(second),
      ]);
      expect(results.whereType<TransactionSaved>(), hasLength(1));
      expect(
        results.whereType<TransactionConfirmationRequired>().single.projected,
        Decimal.parse('-20.50'),
      );
      expect(await repository.getTransactions(), hasLength(1));
    },
  );

  test(
    'inactive category may only be retained by its original transaction',
    () async {
      await insertCash(db, openingBalance: Decimal.fromInt(100));
      await insertCategory(db, id: 'old', name: 'Old', active: false);
      await insertMovement(db, id: 'a', categoryId: 'old');
      await insertMovement(db, id: 'b');
      await expectLater(
        repository.addTransaction(entry(id: 'c', category: 'old')),
        throwsArgumentError,
      );
      await expectLater(
        repository.updateTransaction(entry(id: 'b', category: 'old')),
        throwsArgumentError,
      );
      await repository.updateTransaction(
        entry(category: 'old', note: 'Retained'),
      );
      expect((await repository.findById('a'))!.note, 'Retained');
      expect((await db.categoryDao.findById('old'))!.isActive, isFalse);
      await repository.updateTransaction(entry());
      await expectLater(
        repository.updateTransaction(entry(category: 'old')),
        throwsArgumentError,
      );
    },
  );

  test('assignment is checked again after category deactivation', () async {
    await insertCash(db);
    await insertCategory(db, id: 'custom', name: 'Custom');
    final preview = await pending(
      repository.addTransaction(entry(category: 'custom')),
    );
    await db.categoryDao.updateCategoryStatus(id: 'custom', isActive: false);
    await expectLater(
      repository.confirmTransaction(preview),
      throwsArgumentError,
    );
    expect(await repository.getTransactions(), isEmpty);
  });

  test(
    'rejects missing Cash, invalid assignments, future days and invalid notes',
    () async {
      await expectLater(
        repository.addTransaction(entry()),
        throwsArgumentError,
      );
      await insertCash(db);
      for (final invalid in [
        entry(account: 'bank'),
        entry(category: 'unknown'),
        entry(category: 'salary'),
        entry(date: DateTime.now().add(const Duration(days: 2))),
        entry(note: 'a' * 201),
        entry(note: 'a\u0000b'),
      ]) {
        await expectLater(
          repository.addTransaction(invalid),
          throwsArgumentError,
        );
      }
      expect(await repository.getTransactions(), isEmpty);
    },
  );

  test(
    'a future edit fails and a past-year correction keeps the same ID',
    () async {
      await insertCash(db, openingBalance: Decimal.fromInt(50));
      final now = DateTime.now();
      final tomorrow = DateTime(now.year, now.month, now.day + 1);
      final original = entry(date: now);
      await repository.addTransaction(original);
      await expectLater(
        repository.updateTransaction(entry(date: tomorrow)),
        throwsArgumentError,
      );
      final saved = await repository.findById(original.id);
      expect(saved!.date, DateTime(now.year, now.month, now.day));
      final earlier = DateTime(2020, 2, 29);
      expect(
        await repository.updateTransaction(entry(date: earlier)),
        isA<TransactionSaved>(),
      );
      final edited = (await repository.getTransactions()).single;
      expect(edited.id, original.id);
      expect(edited.date, earlier);
    },
  );

  test(
    'today is valid regardless of time and edits cannot move Cash or replace a missing row',
    () async {
      await insertCash(db);
      final today = DateTime.now();
      await repository.addTransaction(
        entry(
          type: TransactionType.income,
          date: DateTime(today.year, today.month, today.day, 23, 59),
        ),
      );
      await expectLater(
        repository.addTransaction(entry()),
        throwsArgumentError,
      );
      await expectLater(
        repository.updateTransaction(entry(account: 'other')),
        throwsArgumentError,
      );
      await expectLater(
        repository.updateTransaction(entry(id: 'missing')),
        throwsArgumentError,
      );
      await expectLater(
        repository.deleteTransaction('missing'),
        throwsArgumentError,
      );
      expect((await repository.findById('a'))!.accountId, 'cash');
    },
  );

  test('invalid monetary values fail at domain construction', () {
    for (final amount in ['0', '-1', '0.001', '1000000000']) {
      expect(() => entry(amount: amount), throwsRangeError);
    }
  });

  test('failed confirmed write rolls back and permits retry', () async {
    await insertCash(db);
    final preview = await pending(repository.addTransaction(entry()));
    await db.customStatement(
      "CREATE TRIGGER fail_write AFTER INSERT ON transactions BEGIN SELECT RAISE(ABORT, 'failed'); END",
    );
    await expectLater(
      repository.confirmTransaction(preview),
      throwsA(
        isA<RepositoryException>().having(
          (e) => e.kind,
          'kind',
          RepositoryFailureKind.storage,
        ),
      ),
    );
    expect(await repository.getTransactions(), isEmpty);
    await db.customStatement('DROP TRIGGER fail_write');
    expect(
      await repository.confirmTransaction(preview),
      isA<TransactionSaved>(),
    );
  });
}
