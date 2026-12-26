import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:violet_expense_tracker/bindings/drift_repository_binding.dart';
import 'package:violet_expense_tracker/database/app_database.dart';
import 'package:violet_expense_tracker/main.dart';
import 'package:violet_expense_tracker/repositories/contracts/account_repository.dart';
import 'package:violet_expense_tracker/services/hive_service.dart';

import 'database/database_fixtures.dart';
import 'helpers/fake_hive_service.dart';

final _openingBalance = find.byKey(const Key('welcome.openingBalance'));
final _confirm = find.byKey(const Key('welcome.confirmOpeningBalance'));
final _retry = find.text('Retry');

void main() {
  setUp(Get.reset);
  tearDown(Get.reset);

  testWidgets(
    'edit and delete refresh one watched SQLite row and the Home Cash card',
    (tester) async {
      final startup = _StartupFixture(
        prepare: (binding) async {
          await binding.accountRepository.initializeCash(Decimal.fromInt(100));
          await insertMovement(
            binding.database,
            id: 'existing',
            amount: '10.00',
          );
        },
      );
      await startup.launch(tester, FakeHiveService());
      final dao = startup.binding.database.transactionDao;
      final home = find.byKey(const Key('navigation.home'));
      final history = find.byKey(const Key('navigation.transactions'));
      final tile = find.byKey(const ValueKey('transaction.existing'));
      await _pumpUntilVisible(tester, history);
      await tester.tap(history);
      await _pumpUntilVisible(tester, tile);
      await tester.tap(tile);
      final edit = find.byKey(const Key('transaction.edit'));
      await _pumpUntilVisible(tester, edit);
      await tester.ensureVisible(edit);
      await tester.tap(edit);
      final amount = find.byKey(const Key('transaction.amount'));
      await _pumpUntilVisible(tester, amount);
      expect(find.text('10.00'), findsOneWidget);
      await tester.enterText(amount, '18.09');
      final save = find.text('Save changes');
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await _pumpUntilVisible(tester, find.text(r'-$18.09'));
      final rows = await tester.runAsync(dao.getTransactions);
      expect(rows, hasLength(1));
      expect(rows!.single.id, 'existing');
      expect(rows.single.accountId, 'cash');
      expect(rows.single.amount, Decimal.parse('18.09'));
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(tile, findsOneWidget);
      await tester.tap(home);
      await _pumpUntilVisible(tester, find.text(r'$81.91'));

      await tester.tap(history);
      await _pumpUntilVisible(tester, tile);
      await tester.tap(tile);
      final remove = find.byKey(const Key('transaction.delete'));
      await _pumpUntilVisible(tester, remove);
      await tester.ensureVisible(remove);
      await tester.pumpAndSettle();
      await tester.tap(remove);
      final approve = find.widgetWithText(FilledButton, 'Delete');
      await _pumpUntilVisible(tester, approve);
      expect(await tester.runAsync(dao.getTransactions), hasLength(1));
      await tester.tap(approve);
      await _pumpUntilVisible(tester, find.text('No transactions yet'));
      expect(await tester.runAsync(dao.getTransactions), isEmpty);
      await tester.tap(home);
      await _pumpUntilVisible(tester, find.text(r'$100.00'));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'first zero-Cash expense confirms once and reaches Drift history on a narrow phone',
    (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final startup = _StartupFixture(
        prepare: (binding) async {
          await binding.accountRepository.initializeCash(Decimal.zero);
        },
      );
      await startup.launch(tester, FakeHiveService());
      final add = find.byKey(const Key('addTransaction'));
      await _pumpUntilVisible(tester, add);
      await tester.tap(add);
      final food = find.byKey(const Key('transaction.category.food'));
      await _pumpUntilVisible(tester, food);
      await tester.enterText(find.byKey(const Key('transaction.amount')), '50');
      await tester.tap(food);
      final save = find.text('Save');
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await _pumpUntilVisible(tester, find.text('Confirm'));
      final dao = startup.binding.database.transactionDao;
      expect(await tester.runAsync(dao.getTransactions), isEmpty);
      await tester.tap(find.text('Confirm'));
      await _pumpUntilVisible(tester, find.text(r'-$50.00'));
      expect(find.text('Food'), findsOneWidget);
      expect(find.text('Transaction saved'), findsOneWidget);
      final rows = await tester.runAsync(dao.getTransactions);
      expect(rows, hasLength(1));
      expect(rows!.single.amount, Decimal.fromInt(50));
      expect(rows.single.accountId, 'cash');
      await tester.tap(find.byKey(const Key('navigation.home')));
      await _pumpUntilVisible(
        tester,
        find.byKey(const Key('home.cashBalance')),
      );
      expect(find.text(r'-$50.00'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'legacy Hive flag cannot skip explicit zero confirmation at 320 px',
    (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final hive = FakeHiveService();
      hive.settings[HiveService.onboardingCompletedKey] = true;
      final startup = _StartupFixture();
      await startup.launch(tester, hive);
      await _pumpUntilVisible(tester, _openingBalance);

      expect(
        tester.widget<TextFormField>(_openingBalance).controller?.text,
        '0.00',
      );
      expect(
        await tester.runAsync(
          startup.binding.accountRepository.readInitializedCash,
        ),
        isNull,
      );
      expect(find.text('Expenses'), findsNothing);
      expect(tester.takeException(), isNull);
      await _tapConfirm(tester);
      await _pumpUntilVisible(tester, find.text('Expenses'));
      final saved = await tester.runAsync(
        startup.binding.accountRepository.readInitializedCash,
      );
      expect(saved?.openingBalance, Decimal.zero);
      expect(hive.settings[HiveService.onboardingCompletedKey], isTrue);
      expect(Get.find<AppDatabase>(), same(startup.binding.database));
      expect(
        Get.find<AccountRepository>(),
        same(startup.binding.accountRepository),
      );
    },
  );

  testWidgets('returning user skips Welcome and uses the existing Hive shell', (
    tester,
  ) async {
    final startup = _StartupFixture(
      prepare: (binding) async {
        await binding.accountRepository.initializeCash(Decimal.parse('12.34'));
      },
    );
    final hive = FakeHiveService();
    hive.settings[HiveService.themeModeKey] = ThemeMode.dark.name;
    await startup.launch(tester, hive);
    await _pumpUntilVisible(tester, find.text('Expenses'));

    expect(find.byKey(const Key('welcome.scroll')), findsNothing);
    expect(Get.find<HiveService>(), same(hive));
    expect(
      tester.widget<GetMaterialApp>(find.byType(GetMaterialApp)).themeMode,
      ThemeMode.dark,
    );
    final saved = await tester.runAsync(
      startup.binding.accountRepository.readInitializedCash,
    );
    expect(saved?.openingBalance, Decimal.parse('12.34'));
    expect(
      hive.settings.containsKey(HiveService.onboardingCompletedKey),
      isFalse,
    );
  });

  testWidgets(
    'a failed save retains the exact draft and waits for retry before Home',
    (tester) async {
      final startup = _StartupFixture(
        prepare: (binding) => binding.database.customStatement('''
      CREATE TRIGGER fail_completion BEFORE UPDATE OF onboarding_completed ON settings
      BEGIN SELECT RAISE(ABORT, 'Forced completion failure'); END
    '''),
      );
      final hive = FakeHiveService();
      await startup.launch(tester, hive);
      await _pumpUntilVisible(tester, _openingBalance);
      await tester.ensureVisible(_openingBalance);
      await tester.enterText(_openingBalance, '12.34');
      await _tapConfirm(tester);
      await _pumpUntilVisible(
        tester,
        find.byKey(const Key('welcome.saveError')),
      );

      expect(
        tester.widget<TextFormField>(_openingBalance).controller?.text,
        '12.34',
      );
      expect(find.text('Expenses'), findsNothing);
      expect(
        await tester.runAsync(
          startup.binding.accountRepository.readInitializedCash,
        ),
        isNull,
      );
      await tester.runAsync(
        () => startup.binding.database.customStatement(
          'DROP TRIGGER fail_completion',
        ),
      );
      await _tapConfirm(tester);
      await _pumpUntilVisible(tester, find.text('Expenses'));
      final saved = await tester.runAsync(
        startup.binding.accountRepository.readInitializedCash,
      );
      expect(saved?.openingBalance, Decimal.parse('12.34'));
      expect(hive.settings, isEmpty);
    },
  );

  testWidgets(
    'Hive open and settings failures each offer a retry before SQLite opens',
    (tester) async {
      final hive = FakeHiveService()
        ..initializationFailure = HiveError('Temporary open failure')
        ..getSettingFailure = HiveError('Temporary settings read failure');
      final startup = _StartupFixture();
      await startup.launch(tester, hive);
      await _pumpUntilVisible(tester, _retry);
      expect(
        find.textContaining('Could not open your saved expenses'),
        findsOneWidget,
      );
      expect(startup.attempts, 0);
      expect(Get.isRegistered<HiveService>(), isFalse);

      hive.initializationFailure = null;
      await tester.tap(_retry);
      await _pumpUntilVisible(
        tester,
        find.textContaining('Could not load your saved preferences'),
      );
      expect(startup.attempts, 0);

      hive.getSettingFailure = null;
      await tester.tap(_retry);
      await tester.tap(_retry);
      await _pumpUntilVisible(tester, _openingBalance);
      expect(startup.attempts, 1);
    },
  );

  testWidgets(
    'an open failure retries and a read failure reuses the open connection',
    (tester) async {
      final readFailure = _FailCashRead();
      final startup = _StartupFixture(
        failFirstOpen: true,
        interceptor: readFailure,
      );
      await startup.launch(tester, FakeHiveService());
      await _pumpUntilVisible(tester, _retry);
      expect(
        find.textContaining('Could not open your Cash database'),
        findsOneWidget,
      );
      expect(Get.isRegistered<AppDatabase>(), isFalse);

      await tester.tap(_retry);
      await _pumpUntilVisible(
        tester,
        find.textContaining('Could not read your Cash setup'),
      );
      expect(startup.attempts, 2);
      expect(Get.isRegistered<AppDatabase>(), isFalse);
      expect(find.byKey(const Key('welcome.scroll')), findsNothing);
      final openDatabase = startup.binding.database;

      readFailure.enabled = false;
      await tester.tap(_retry);
      await _pumpUntilVisible(tester, _openingBalance);
      expect(startup.attempts, 2);
      expect(Get.find<AppDatabase>(), same(openDatabase));
    },
  );

  testWidgets(
    'missing Settings blocks both routes and stays missing on retry',
    (tester) async {
      final startup = _StartupFixture(
        prepare: (binding) async {
          await binding.accountRepository.initializeCash(
            Decimal.parse('12.34'),
          );
          await binding.database.delete(binding.database.settings).go();
        },
      );
      await startup.launch(tester, FakeHiveService());
      final error = find.textContaining(
        'Saved Cash setup is incomplete or inconsistent',
      );
      await _pumpUntilVisible(tester, error);
      expect(find.byKey(const Key('welcome.scroll')), findsNothing);
      expect(find.text('Expenses'), findsNothing);

      await tester.tap(_retry);
      await _pumpUntilVisible(tester, error);
      expect(startup.attempts, 1);
      final db = startup.binding.database;
      expect(
        await tester.runAsync(() => db.select(db.settings).get()),
        isEmpty,
      );
      final cash = await tester.runAsync(
        startup.binding.accountRepository.findCash,
      );
      expect(cash?.openingBalance, Decimal.parse('12.34'));
    },
  );
}

class _StartupFixture {
  _StartupFixture({this.prepare, this.failFirstOpen = false, this.interceptor});

  final Future<void> Function(DriftRepositoryBinding)? prepare;
  final bool failFirstOpen;
  final QueryInterceptor? interceptor;
  int attempts = 0;
  late DriftRepositoryBinding binding;

  Future<void> launch(WidgetTester tester, FakeHiveService hive) =>
      tester.pumpWidget(
        VioletExpenseTrackerApp(hiveService: hive, initializeDrift: _open),
      );

  Future<DriftRepositoryBinding> _open() async {
    attempts++;
    if (failFirstOpen && attempts == 1) {
      throw StateError('Temporary open failure');
    }
    final executor = NativeDatabase.memory();
    final hook = interceptor;
    binding = await DriftRepositoryBinding.initialize(
      executor: hook == null ? executor : executor.interceptWith(hook),
    );
    await prepare?.call(binding);
    return binding;
  }
}

class _FailCashRead extends QueryInterceptor {
  bool enabled = true;

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    if (enabled && statement.startsWith('SELECT onboarding_completed')) {
      throw StateError('Temporary Cash read failure');
    }
    return super.runSelect(executor, statement, args);
  }
}

Future<void> _tapConfirm(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    _confirm,
    150,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(_confirm);
}

Future<void> _pumpUntilVisible(WidgetTester tester, Finder finder) async {
  for (var attempt = 0; attempt < 100; attempt++) {
    await tester.pump(const Duration(milliseconds: 25));
    if (finder.evaluate().isNotEmpty) {
      await tester.pumpAndSettle();
      return;
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
  }
  expect(finder, findsOneWidget);
}
