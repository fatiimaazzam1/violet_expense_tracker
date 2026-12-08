import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:violet_expense_tracker/bindings/drift_repository_binding.dart';
import 'package:violet_expense_tracker/database/app_database.dart';
import 'package:violet_expense_tracker/repositories/contracts/account_repository.dart';
import 'package:violet_expense_tracker/repositories/contracts/category_repository.dart';
import 'package:violet_expense_tracker/repositories/contracts/settings_repository.dart';
import 'package:violet_expense_tracker/repositories/contracts/transaction_repository.dart';

import '../database/database_fixtures.dart';

void main() {
  tearDown(Get.reset);

  test(
    'registers one initialized database and all four repository interfaces',
    () async {
      final binding = await DriftRepositoryBinding.initialize(
        executor: NativeDatabase.memory(),
      );
      addTearDown(binding.database.close);
      expect(Get.isRegistered<AppDatabase>(), isFalse);
      binding.dependencies();

      final db = Get.find<AppDatabase>();
      expect(db, same(binding.database));
      expect(Get.find<AccountRepository>(), same(binding.accountRepository));
      expect(
        (await Get.find<CategoryRepository>().findById('food'))?.name,
        'Food',
      );
      expect(
        (await Get.find<SettingsRepository>().getSettings())
            .onboardingCompleted,
        isFalse,
      );
      await insertCash(db);
      await insertMovement(db);
      expect((await Get.find<AccountRepository>().findCash())?.id, 'cash');
      expect(
        (await Get.find<TransactionRepository>().findById('movement'))?.amount,
        Decimal.parse('1.25'),
      );
      expect(() => binding.dependencies(), throwsStateError);
      expect(Get.find<AppDatabase>(), same(db));
    },
  );

  test(
    'failed initialization closes the executor and can be retried',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'violet-binding-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final file = File(
        '${directory.path}${Platform.pathSeparator}test.sqlite',
      );
      final collision = AppDatabase(NativeDatabase(file));
      try {
        await insertCategory(collision, id: 'collision', name: 'Shopping');
      } finally {
        await collision.close();
      }

      final tracker = _CloseTracker();
      final executor = NativeDatabase(file).interceptWith(tracker);
      await expectLater(
        DriftRepositoryBinding.initialize(executor: executor),
        throwsA(isA<SqliteException>()),
      );
      expect(tracker.closed, isTrue);
      expect(Get.isRegistered<AppDatabase>(), isFalse);
      expect(Get.isRegistered<AccountRepository>(), isFalse);
      expect(Get.isRegistered<CategoryRepository>(), isFalse);
      expect(Get.isRegistered<TransactionRepository>(), isFalse);
      expect(Get.isRegistered<SettingsRepository>(), isFalse);

      final repair = AppDatabase(NativeDatabase(file));
      try {
        await repair.delete(repair.categories).go();
      } finally {
        await repair.close();
      }
      final retry = await DriftRepositoryBinding.initialize(
        executor: NativeDatabase(file),
      );
      addTearDown(retry.database.close);
      retry.dependencies();
      expect(
        (await Get.find<CategoryRepository>().findById('shopping'))?.isDefault,
        isTrue,
      );
    },
  );
}

class _CloseTracker extends QueryInterceptor {
  bool closed = false;

  @override
  Future<void> close(QueryExecutor executor) async {
    await super.close(executor);
    closed = true;
  }
}
