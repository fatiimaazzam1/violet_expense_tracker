import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:violet_expense_tracker/bindings/main_binding.dart';
import 'package:violet_expense_tracker/controllers/transaction_controller.dart';
import 'package:violet_expense_tracker/domain/models/transaction.dart';
import 'package:violet_expense_tracker/domain/models/transaction_type.dart';
import 'package:violet_expense_tracker/repositories/contracts/transaction_repository.dart';
import 'package:violet_expense_tracker/repositories/errors/repository_exception.dart';

import '../helpers/fake_transaction_repository.dart';

void main() {
  late _Repository repository;
  late TransactionController controller;

  final original = Transaction(
    id: 'a',
    accountId: 'cash',
    categoryId: 'salary',
    type: TransactionType.income,
    amount: Decimal.fromInt(20),
    date: DateTime(2024, 1, 1),
  );
  final expense = Transaction(
    id: 'a',
    accountId: 'cash',
    categoryId: 'food',
    type: TransactionType.expense,
    amount: Decimal.fromInt(5),
    date: DateTime(2024, 2, 1),
  );
  final preview = TransactionConfirmationRequired(
    previous: null,
    proposed: expense,
    current: Decimal.zero,
    projected: Decimal.fromInt(-5),
  );
  const failure = RepositoryException(
    operation: 'write',
    kind: RepositoryFailureKind.storage,
    cause: 'Simulated failure',
  );

  setUp(() {
    Get.testMode = true;
    repository = _Repository();
    Get.put<TransactionRepository>(repository);
    MainBinding().dependencies();
    controller = Get.find<TransactionController>();
  });

  tearDown(() async {
    Get.reset();
    for (final stream in repository.streams) {
      await stream.close();
    }
    Get.testMode = false;
  });

  test(
    'one shared subscription replaces history in repository order',
    () async {
      expect(controller.isLoading.value, isTrue);
      MainBinding().dependencies();
      expect(Get.find<TransactionController>(), same(controller));
      expect(repository.streams, hasLength(1));
      await controller.retry();
      expect(repository.streams, hasLength(1));

      repository.history.add([]);
      expect(controller.isLoading.value, isFalse);
      expect(controller.error.value, isNull);
      expect(controller.transactions, isEmpty);
      repository.history.add([original, expense]);
      expect(controller.transactions, [original, expense]);
      repository.history.add([expense]);
      expect(controller.transactions, [expense]);
    },
  );

  test(
    'read failure keeps last data and one retry replaces the listener',
    () async {
      final first = repository.history;
      first.add([original]);
      first.addError(failure);
      expect(controller.error.value, isNotNull);
      expect(controller.isLoading.value, isFalse);
      expect(controller.transactions, [original]);
      expect(first.hasListener, isFalse);

      final retry = controller.retry();
      expect(controller.isLoading.value, isTrue);
      expect(controller.error.value, isNull);
      await controller.retry();
      await retry;
      expect(repository.streams, hasLength(2));
      repository.history.add([]);
      expect(controller.isLoading.value, isFalse);
      expect(controller.transactions, isEmpty);
    },
  );

  test('unexpected stream completion allows retry even after data', () async {
    repository.history.add([original]);
    await repository.history.close();
    expect(controller.error.value, isNotNull);
    expect(controller.isLoading.value, isFalse);
    expect(controller.transactions, [original]);

    await controller.retry();
    repository.history.add([expense]);
    expect(controller.transactions, [expense]);
    expect(controller.error.value, isNull);
  });

  test('retry recovers if the watch fails to start', () async {
    repository.history.addError(failure);
    repository.watchFailure = failure;
    await controller.retry();
    expect(controller.isLoading.value, isFalse);
    expect(controller.error.value, isNotNull);
    repository.watchFailure = null;
    await controller.retry();
    repository.history.add([expense]);
    expect(controller.transactions, [expense]);
    expect(controller.error.value, isNull);
  });

  test('closing during asynchronous cleanup prevents resubscription', () async {
    repository.history.add([]);
    final gate = repository.cancellationGate = Completer<void>();
    final retry = controller.retry();
    expect(repository.history.hasListener, isFalse);
    await Get.delete<TransactionController>(force: true);
    gate.complete();
    await retry;
    expect(repository.streams, hasLength(1));
    expect(controller.isClosed, isTrue);
  });

  test(
    'add and edit return saved results and history follows only the watch',
    () async {
      repository.history.add([]);
      final added = TransactionSaved(original);
      repository.result = added;
      expect(await controller.addTransaction(original), same(added));
      expect(repository.adds.single, same(original));
      expect(controller.transactions, isEmpty);

      repository.history.add([original]);
      final edited = TransactionSaved(expense);
      repository.result = edited;
      expect(await controller.updateTransaction(expense), same(edited));
      expect(repository.edits.single, same(expense));
      expect(controller.transactions, [original]);
      repository.history.add([expense]);
      expect(controller.transactions, [expense]);
      expect(controller.pendingConfirmation.value, isNull);
      expect(controller.isSaving.value, isFalse);
      expect(repository.streams, hasLength(1));
    },
  );

  test(
    'a pending add blocks other writes and can be rejected locally',
    () async {
      repository.result = preview;
      expect(await controller.addTransaction(expense), same(preview));
      expect(controller.pendingConfirmation.value, same(preview));
      expect(controller.isSaving.value, isFalse);
      expect(controller.writeError.value, isNull);
      expect(await controller.addTransaction(expense), isNull);
      expect(await controller.updateTransaction(original), isNull);
      expect(await controller.deleteTransaction(original.id), isNull);
      controller.cancelConfirmation(preview);
      expect(controller.pendingConfirmation.value, isNull);
      expect(await controller.confirmTransaction(preview), isNull);
      expect(repository.approvals, isEmpty);
      expect(repository.adds, [expense]);
      expect(repository.edits, isEmpty);
      expect(repository.deletes, isEmpty);
      expect(controller.transactions, isEmpty);

      repository.result = TransactionSaved(original);
      expect(
        await controller.addTransaction(original),
        isA<TransactionSaved>(),
      );
    },
  );

  test(
    'an edit can require repeated approval and rejects stale dialog actions',
    () async {
      final edit = TransactionConfirmationRequired(
        previous: original,
        proposed: expense,
        current: original.amount,
        projected: -expense.amount,
      );
      final revised = TransactionConfirmationRequired(
        previous: original,
        proposed: expense,
        current: Decimal.fromInt(19),
        projected: Decimal.fromInt(-6),
      );
      repository.history.add([original]);
      repository.result = edit;
      expect(await controller.updateTransaction(expense), same(edit));
      expect(repository.approvals, isEmpty);

      repository.result = revised;
      expect(await controller.confirmTransaction(edit), same(revised));
      expect(controller.pendingConfirmation.value, same(revised));
      expect(controller.transactions, [original]);
      expect(await controller.confirmTransaction(edit), isNull);
      controller.cancelConfirmation(edit);
      expect(controller.pendingConfirmation.value, same(revised));
      expect(repository.approvals, [edit]);

      final saved = TransactionSaved(expense);
      repository.result = saved;
      expect(await controller.confirmTransaction(revised), same(saved));
      expect(controller.pendingConfirmation.value, isNull);
      expect(await controller.confirmTransaction(revised), isNull);
      expect(repository.approvals, [edit, revised]);
      expect(repository.edits, [expense]);
    },
  );

  test('ordinary deletion waits for approval and stream removal', () async {
    final deletion = TransactionConfirmationRequired(
      previous: expense,
      proposed: null,
      current: Decimal.fromInt(-5),
      projected: Decimal.zero,
    );
    repository.history.add([expense]);
    repository.result = deletion;
    expect(await controller.deleteTransaction(expense.id), same(deletion));
    expect(repository.deletes, [expense.id]);
    expect(repository.approvals, isEmpty);
    expect(controller.transactions, [expense]);

    repository.result = TransactionSaved(expense);
    expect(
      await controller.confirmTransaction(deletion),
      isA<TransactionSaved>(),
    );
    expect(repository.approvals.single, same(deletion));
    expect(controller.pendingConfirmation.value, isNull);
    expect(controller.transactions, [expense]);
    repository.history.add([]);
    expect(controller.transactions, isEmpty);
  });

  test('one saving guard covers all submissions and approval', () async {
    final add = repository.gate = Completer<TransactionWriteResult>();
    final first = controller.addTransaction(expense);
    expect(controller.isSaving.value, isTrue);
    expect(await controller.addTransaction(expense), isNull);
    expect(await controller.updateTransaction(original), isNull);
    expect(await controller.deleteTransaction(original.id), isNull);
    expect(repository.adds, [expense]);
    expect(repository.edits, isEmpty);
    expect(repository.deletes, isEmpty);
    add.complete(preview);
    expect(await first, same(preview));
    expect(controller.isSaving.value, isFalse);

    final confirmation = repository.gate = Completer<TransactionWriteResult>();
    final approval = controller.confirmTransaction(preview);
    expect(controller.isSaving.value, isTrue);
    expect(await controller.confirmTransaction(preview), isNull);
    controller.cancelConfirmation(preview);
    expect(controller.pendingConfirmation.value, same(preview));
    expect(repository.approvals, [preview]);
    confirmation.complete(TransactionSaved(expense));
    expect(await approval, isA<TransactionSaved>());
    expect(controller.isSaving.value, isFalse);
    expect(controller.pendingConfirmation.value, isNull);
  });

  test('storage failure keeps approval available for explicit retry', () async {
    repository.result = preview;
    await controller.addTransaction(expense);
    repository.writeFailure = failure;
    expect(await controller.confirmTransaction(preview), isNull);
    expect(controller.writeError.value, contains('retry'));
    expect(controller.error.value, isNull);
    expect(controller.isSaving.value, isFalse);
    expect(controller.pendingConfirmation.value, same(preview));

    repository.writeFailure = null;
    repository.result = TransactionSaved(expense);
    expect(
      await controller.confirmTransaction(preview),
      isA<TransactionSaved>(),
    );
    expect(repository.approvals, [preview, preview]);
    expect(controller.writeError.value, isNull);
    expect(controller.pendingConfirmation.value, isNull);
  });

  test(
    'rejected assignment clears invalid approval and allows correction',
    () async {
      repository.result = preview;
      await controller.addTransaction(expense);
      repository.writeFailure = ArgumentError('Choose an active category.');
      expect(await controller.confirmTransaction(preview), isNull);
      expect(controller.writeError.value, 'Choose an active category.');
      expect(controller.pendingConfirmation.value, isNull);
      expect(controller.isSaving.value, isFalse);
      expect(await controller.confirmTransaction(preview), isNull);

      repository.writeFailure = null;
      repository.result = TransactionSaved(original);
      expect(
        await controller.addTransaction(original),
        isA<TransactionSaved>(),
      );
      expect(controller.writeError.value, isNull);
    },
  );

  test('read errors and failed deletions recover independently', () async {
    repository.history.add([original]);
    repository.history.addError(failure);
    repository.writeFailure = failure;
    expect(await controller.deleteTransaction(original.id), isNull);
    expect(controller.writeError.value, isNotNull);
    expect(controller.error.value, isNotNull);
    expect(controller.transactions, [original]);
    expect(controller.isSaving.value, isFalse);
    await controller.retry();
    repository.history.add([original]);
    expect(controller.error.value, isNull);
    expect(controller.writeError.value, isNotNull);
  });

  test(
    'closing cancels history and ignores late results and new writes',
    () async {
      final gate = repository.gate = Completer<TransactionWriteResult>();
      final saving = controller.addTransaction(expense);
      await Get.delete<TransactionController>(force: true);
      expect(repository.history.hasListener, isFalse);
      gate.complete(preview);
      expect(await saving, isNull);
      expect(controller.pendingConfirmation.value, isNull);
      expect(await controller.deleteTransaction(original.id), isNull);
      expect(repository.deletes, isEmpty);
      await controller.retry();
      expect(repository.streams, hasLength(1));
    },
  );
}

class _Repository extends FakeTransactionRepository {
  _Repository() : super(failFirstRead: false);

  final streams = <StreamController<List<Transaction>>>[];
  StreamController<List<Transaction>> get history => streams.last;
  Completer<void>? cancellationGate;
  RepositoryException? watchFailure;

  final adds = <Transaction>[];
  final edits = <Transaction>[];
  final deletes = <String>[];
  final approvals = <TransactionConfirmationRequired>[];
  late TransactionWriteResult result;
  Completer<TransactionWriteResult>? gate;
  Object? writeFailure;

  @override
  Stream<List<Transaction>> watchTransactions() {
    final failure = watchFailure;
    if (failure != null) throw failure;
    final stream = StreamController<List<Transaction>>(
      sync: true,
      onCancel: () => cancellationGate?.future,
    );
    streams.add(stream);
    return stream.stream;
  }

  Future<TransactionWriteResult> _respond() async {
    final failure = writeFailure;
    if (failure != null) throw failure;
    if (gate != null) return gate!.future;
    return result;
  }

  @override
  Future<TransactionWriteResult> addTransaction(Transaction transaction) {
    adds.add(transaction);
    return _respond();
  }

  @override
  Future<TransactionWriteResult> updateTransaction(Transaction transaction) {
    edits.add(transaction);
    return _respond();
  }

  @override
  Future<TransactionWriteResult> deleteTransaction(String id) {
    deletes.add(id);
    return _respond();
  }

  @override
  Future<TransactionWriteResult> confirmTransaction(
    TransactionConfirmationRequired request,
  ) {
    approvals.add(request);
    return _respond();
  }
}
