import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:violet_expense_tracker/database/app_database.dart';
import 'package:violet_expense_tracker/database/daos/transaction_dao.dart';

import '../database_fixtures.dart';

void main() {
  late AppDatabase db;
  late TransactionDao dao;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.initialize();
    await insertCash(db);
    dao = db.transactionDao;
  });

  TransactionRow row(String id, String date, {String? note}) => TransactionRow(
    id: id,
    accountId: 'cash',
    categoryId: 'food',
    type: 'expense',
    amount: Decimal.parse('0.01'),
    localDate: date,
    note: note,
  );

  test('history is newest first with deterministic same-day order', () async {
    await dao.insertTransaction(row('a', '2023-01-01'));
    await dao.insertTransaction(row('c', '2024-02-29'));
    await dao.insertTransaction(row('b', '2024-02-29'));
    final rows = await dao.getTransactions();
    expect(rows.map((entry) => entry.id), ['b', 'c', 'a']);
    expect(await dao.watchTransactions().first, rows);
    expect((await dao.findById('a'))!.amount, Decimal.parse('0.01'));
  });

  test('watch reflects committed inserts, updates and deletes', () async {
    final events = StreamIterator(dao.watchTransactions());
    addTearDown(events.cancel);
    expect(await events.moveNext(), isTrue);
    expect(events.current, isEmpty);

    final original = row('a', '2024-02-29', note: 'Lunch');
    final edited = row('a', '2024-01-01');
    var next = events.moveNext();
    await dao.insertTransaction(original);
    expect(await next, isTrue);
    expect(events.current, [original]);

    next = events.moveNext();
    expect(await dao.updateTransaction(edited), 1);
    expect(await next, isTrue);
    expect(events.current, [edited]);

    next = events.moveNext();
    expect(await dao.deleteTransaction('a'), 1);
    expect(await next, isTrue);
    expect(events.current, isEmpty);
    expect(await dao.updateTransaction(edited), 0);
    expect(await dao.deleteTransaction('a'), 0);
  });

  test('duplicate insertion fails without replacing stored data', () async {
    final original = row('a', '2024-02-29');
    await dao.insertTransaction(original);
    await expectLater(
      dao.insertTransaction(row('a', '2024-01-01')),
      throwsA(isA<SqliteException>()),
    );
    expect(await dao.findById('a'), original);
  });
}
