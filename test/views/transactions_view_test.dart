import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:violet_expense_tracker/controllers/settings_controller.dart';
import 'package:violet_expense_tracker/controllers/transaction_controller.dart';
import 'package:violet_expense_tracker/domain/models/category.dart';
import 'package:violet_expense_tracker/domain/models/transaction.dart';
import 'package:violet_expense_tracker/domain/models/transaction_type.dart';
import 'package:violet_expense_tracker/repositories/contracts/account_repository.dart';
import 'package:violet_expense_tracker/repositories/contracts/category_repository.dart';
import 'package:violet_expense_tracker/repositories/contracts/transaction_repository.dart';
import 'package:violet_expense_tracker/repositories/errors/repository_exception.dart';
import 'package:violet_expense_tracker/routes/app_pages.dart';
import 'package:violet_expense_tracker/routes/app_routes.dart';
import 'package:violet_expense_tracker/services/hive_service.dart';

import '../helpers/fake_account_repository.dart';
import '../helpers/fake_category_repository.dart';
import '../helpers/fake_hive_service.dart';
import '../helpers/fake_transaction_repository.dart';

void main() {
  late _Transactions repository;
  late FakeCategoryRepository categories;
  final food = Category(
    id: 'food',
    name: 'Food',
    type: TransactionType.expense,
    iconKey: 'food',
    isDefault: true,
    isActive: true,
  );
  final salary = Category(
    id: 'salary',
    name: 'Salary',
    type: TransactionType.income,
    iconKey: 'wallet',
    isDefault: true,
    isActive: true,
  );
  final retired = Category(
    id: 'old',
    name: 'Old books',
    type: TransactionType.expense,
    iconKey: 'tag',
    isDefault: false,
    isActive: false,
  );
  final income = Transaction(
    id: 'pay',
    type: TransactionType.income,
    accountId: 'cash',
    categoryId: 'salary',
    amount: Decimal.parse('30.01'),
    date: DateTime(2024, 2, 29, 19),
  );
  final expense = Transaction(
    id: 'books',
    type: TransactionType.expense,
    accountId: 'cash',
    categoryId: 'old',
    amount: Decimal.parse('4.30'),
    date: DateTime(2024, 2, 29, 1),
    note: 'Library',
  );
  const failure = RepositoryException(
    operation: 'addTransaction',
    kind: RepositoryFailureKind.storage,
    cause: 'Test failure',
  );

  setUp(() {
    Get.testMode = true;
    repository = _Transactions();
    categories = FakeCategoryRepository(
      categories: [food, salary, retired],
      emitInitialCategories: true,
    );
  });

  tearDown(() async {
    Get.reset();
    for (final stream in categories.streams) {
      await stream.close();
    }
    for (final stream in repository.streams) {
      await stream.close();
    }
    Get.testMode = false;
  });

  Future<void> openHistory(
    WidgetTester tester, {
    List<Transaction>? rows = const [],
  }) async {
    final hive = FakeHiveService();
    await tester.pumpWidget(
      GetMaterialApp(
        initialBinding: BindingsBuilder(() {
          Get.put<HiveService>(hive);
          Get.put<SettingsController>(SettingsController(hive));
          Get.put<AccountRepository>(FakeAccountRepository(hasCash: true));
          Get.put<CategoryRepository>(categories);
          Get.put<TransactionRepository>(repository);
        }),
        initialRoute: AppRoutes.home,
        getPages: AppPages.routes,
      ),
    );
    await tester.pump();
    if (rows != null) repository.emitHistory(rows);
    await tester.tap(find.byKey(const Key('navigation.transactions')));
    if (rows == null) {
      await tester.pump(const Duration(milliseconds: 500));
    } else {
      await tester.pumpAndSettle();
    }
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openForm(WidgetTester tester) async {
    await openHistory(tester);
    await tap(tester, find.byKey(const Key('addTransaction')));
    expect(Get.currentRoute, AppRoutes.addTransaction);
  }

  final amount = find.byKey(const Key('transaction.amount'));
  final note = find.byKey(const Key('transaction.note'));
  final save = find.text('Save');
  Future<void> fillExpense(WidgetTester tester) async {
    await tester.enterText(amount, '12.50');
    await tap(tester, find.text('Food'));
    await tester.enterText(note, 'Lunch');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
  }

  final filters = find.byKey(const Key('transactions.filters'));
  Finder categoryChip(Category category) =>
      find.byKey(ValueKey('transactions.filter.category.${category.id}'));
  Finder tile(Transaction row) => find.byKey(ValueKey('transaction.${row.id}'));

  Future<void> chooseDay(
    WidgetTester tester,
    String label,
    DateTime date,
  ) async {
    await tap(tester, find.text(label));
    final picker = tester.widget<DatePickerDialog>(
      find.byType(DatePickerDialog),
    );
    expect(picker.firstDate.isBefore(date), isTrue);
    expect(DateUtils.isSameDay(picker.lastDate, DateTime.now()), isTrue);
    await tap(tester, find.byTooltip('Switch to input'));
    final input = find.descendant(
      of: find.byType(DatePickerDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(input, DateFormat('MM/dd/yyyy').format(date));
    await tap(tester, find.text('OK'));
    expect(find.byType(DatePickerDialog), findsNothing);
  }

  final meal = Transaction(
    id: 'meal',
    type: TransactionType.expense,
    accountId: 'cash',
    categoryId: food.id,
    amount: Decimal.parse('0.50'),
    date: expense.date,
    note: 'Lunch',
  );

  final edit = find.byKey(const Key('transaction.edit'));
  final remove = find.byKey(const Key('transaction.delete'));
  final update = find.text('Save changes');
  final approveDelete = find.descendant(
    of: find.byType(AlertDialog),
    matching: find.text('Delete'),
  );
  Future<void> openEdit(WidgetTester tester, Transaction original) async {
    await openHistory(tester, rows: [original]);
    await tap(tester, tile(original));
    await tap(tester, edit);
    expect(Get.currentRoute, AppRoutes.editTransaction);
  }

  TransactionConfirmationRequired preview(
    Transaction previous, {
    Transaction? proposed,
    int current = 10,
    int projected = 14,
  }) => TransactionConfirmationRequired(
    previous: previous,
    proposed: proposed,
    current: Decimal.fromInt(current),
    projected: Decimal.fromInt(projected),
  );

  testWidgets(
    'edit prefills exact values and retains only its own inactive category',
    (tester) async {
      await openEdit(tester, expense);
      expect(find.text('Edit Transaction'), findsOneWidget);
      expect(find.text('4.30'), findsOneWidget);
      expect(find.text(expense.note!), findsOneWidget);
      expect(find.textContaining('2024-02-29'), findsOneWidget);
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, retired.name))
            .selected,
        isTrue,
      );
      expect(find.text(salary.name), findsNothing);

      await tester.enterText(amount, '18.09');
      await tester.enterText(note, 'Updated note');
      await tap(tester, update);
      final edited = repository.edits.single;
      expect(edited.id, expense.id);
      expect(edited.accountId, expense.accountId);
      expect(edited.categoryId, retired.id);
      expect(edited.type, expense.type);
      expect(edited.amount, Decimal.parse('18.09'));
      expect(edited.note, 'Updated note');
      expect(DateUtils.isSameDay(edited.date, expense.date), isTrue);
      expect(repository.adds, isEmpty);
      expect(Get.currentRoute, AppRoutes.transactionDetails);
      expect(find.text('Updated note'), findsOneWidget);
      expect(find.text('Transaction updated'), findsOneWidget);
      expect(repository.cashReads, 2);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text(r'-$18.09'), findsOneWidget);
      expect(repository.streams, hasLength(1));
    },
  );

  testWidgets(
    'changing type requires an active assignment, failed edit preserves the draft',
    (tester) async {
      await openHistory(tester, rows: [income, expense]);
      await tap(tester, find.text('Expense'));
      await tap(tester, tile(expense));
      await tap(tester, edit);
      await tap(tester, find.text('Income'));
      expect(find.text(retired.name), findsNothing);
      await tap(tester, update);
      expect(find.text('Choose a category.'), findsOneWidget);
      expect(repository.edits, isEmpty);
      await tap(tester, find.text('Expense'));
      expect(find.text(retired.name), findsNothing);
      await tap(tester, find.text('Income'));
      await tap(tester, find.text(salary.name));
      await tester.enterText(amount, '0.001');
      await tap(tester, update);
      expect(repository.edits, isEmpty);
      await tester.enterText(amount, '25.67');
      await tester.enterText(note, 'New role');
      repository.failure = failure;
      await tap(tester, update);
      expect(Get.currentRoute, AppRoutes.editTransaction);
      expect(find.textContaining('retry'), findsOneWidget);
      expect(find.text('25.67'), findsOneWidget);
      expect(find.text('New role'), findsOneWidget);
      expect(repository.cashReads, 1);
      repository.emitHistory([income, expense]);
      await tester.pumpAndSettle();
      expect(find.text('25.67'), findsOneWidget);
      repository.failure = null;
      await tap(tester, update);
      final saved = repository.edits.last;
      expect(saved.type, TransactionType.income);
      expect(saved.categoryId, salary.id);
      expect(saved.id, expense.id);
      expect(saved.accountId, expense.accountId);
      expect(saved.note, 'New role');
      expect(Get.currentRoute, AppRoutes.transactionDetails);
      expect(find.text('New role'), findsOneWidget);
      expect(repository.cashReads, 2);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('No matching transactions'), findsOneWidget);
    },
  );

  testWidgets(
    'edit confirmation cancellation and renewal require new decisions',
    (tester) async {
      await openEdit(tester, income);
      await tester.enterText(amount, '5.00');
      final draft = Transaction(
        id: income.id,
        accountId: income.accountId,
        categoryId: income.categoryId,
        type: income.type,
        amount: Decimal.fromInt(5),
        date: income.date,
      );
      final first = preview(
        income,
        proposed: draft,
        current: 10,
        projected: -15,
      );
      final renewed = preview(
        income,
        proposed: draft,
        current: 8,
        projected: -17,
      );
      repository.outcomes.addAll([
        first,
        first,
        renewed,
        TransactionSaved(draft),
      ]);
      await tap(tester, update);
      await tap(tester, find.text('Cancel').last);
      expect(repository.approvals, isEmpty);
      expect(find.text('5.00'), findsOneWidget);
      expect(repository.cashReads, 1);
      await tap(tester, update);
      await tap(tester, find.text('Confirm'));
      expect(repository.approvals.single, same(first));
      expect(find.textContaining(r'-$17.00'), findsOneWidget);
      expect(Get.currentRoute, AppRoutes.editTransaction);
      await tap(tester, find.text('Confirm'));
      expect(repository.approvals.last, same(renewed));
      expect(repository.cashReads, 2);
      expect(Get.currentRoute, AppRoutes.transactionDetails);
    },
  );

  testWidgets(
    'ordinary delete requires consent and cancellation keeps Details intact',
    (tester) async {
      await openHistory(tester, rows: [expense]);
      await tap(tester, tile(expense));
      repository.outcomes.add(preview(expense));
      await tap(tester, remove);
      expect(find.text('Delete transaction?'), findsOneWidget);
      expect(find.text('Negative Cash balance'), findsNothing);
      expect(repository.approvals, isEmpty);
      await tap(tester, find.text('Cancel'));
      expect(repository.approvals, isEmpty);
      expect(repository.cashReads, 1);
      expect(
        Get.find<TransactionController>().pendingConfirmation.value,
        isNull,
      );
      expect(Get.currentRoute, AppRoutes.transactionDetails);
      expect(find.text(expense.note!), findsOneWidget);
      expect(remove, findsOneWidget);
    },
  );

  testWidgets(
    'confirmed delete rechecks renewed warning and preserves the history tab',
    (tester) async {
      await openHistory(tester, rows: [expense, income]);
      await tap(tester, find.text('Income'));
      await tap(tester, tile(income));
      final first = preview(income, current: 45, projected: 15);
      final changed = preview(income, current: 5, projected: -25);
      repository.outcomes.addAll([first, changed, TransactionSaved(income)]);
      await tap(tester, remove);
      expect(find.text('Negative Cash balance'), findsNothing);
      await tap(tester, approveDelete);
      expect(repository.approvals.single, same(first));
      expect(find.text('Negative Cash balance'), findsOneWidget);
      expect(find.textContaining(r'-$25.00'), findsOneWidget);
      expect(Get.currentRoute, AppRoutes.transactionDetails);
      expect(repository.cashReads, 1);
      await tap(tester, approveDelete);
      expect(repository.approvals.last, same(changed));
      expect(repository.deletedIds, [income.id]);
      expect(Get.currentRoute, AppRoutes.home);
      expect(find.text('Transaction deleted'), findsOneWidget);
      expect(find.text('No matching transactions'), findsOneWidget);
      expect(repository.cashReads, 2);
      expect(repository.streams, hasLength(1));
    },
  );

  testWidgets(
    'failed delete approval stays on Details and retries with a fresh preview',
    (tester) async {
      await openHistory(tester, rows: [expense]);
      await tap(tester, tile(expense));
      final first = preview(expense);
      final second = preview(expense);
      repository.outcomes.addAll([first, second, TransactionSaved(expense)]);
      await tap(tester, remove);
      repository.failure = failure;
      await tap(tester, approveDelete);
      expect(find.byKey(const Key('transaction.deleteError')), findsOneWidget);
      expect(Get.currentRoute, AppRoutes.transactionDetails);
      expect(
        Get.find<TransactionController>().pendingConfirmation.value,
        isNull,
      );
      expect(repository.cashReads, 1);
      expect(find.text(expense.note!), findsOneWidget);
      repository.failure = null;
      await tap(tester, remove);
      expect(repository.approvals, hasLength(1));
      await tap(tester, approveDelete);
      expect(repository.approvals.last, same(second));
      expect(repository.deletedIds, [expense.id, expense.id]);
      expect(find.text('Transaction deleted'), findsOneWidget);
      expect(repository.cashReads, 2);
    },
  );

  testWidgets(
    'daily headers change by tab while signed rows keep their colors',
    (tester) async {
      await openHistory(tester, rows: [income, expense, meal]);
      final day = find.text(DateFormat.yMMMd('en_US').format(income.date));
      final theme = Theme.of(tester.element(day));
      final green = Colors.green.shade800;
      final red = Colors.red.shade800;
      Color? textColor(String label) =>
          tester.widget<Text>(find.text(label)).style?.color;

      expect(textColor(r'Income +$30.01'), green);
      expect(textColor(r'Expense -$4.80'), red);
      expect(textColor(r'+$30.01'), green);
      expect(textColor(r'-$4.30'), red);

      for (final (tab, total, row, color) in [
        ('Income', r'$30.01', r'+$30.01', green),
        ('Expense', r'$4.80', r'-$4.30', red),
      ]) {
        await tap(tester, find.text(tab));
        expect(find.textContaining('Income '), findsNothing);
        expect(find.textContaining('Expense '), findsNothing);
        expect(find.textContaining(r'$0.00'), findsNothing);
        expect(textColor(total), theme.colorScheme.onSurfaceVariant);
        expect(
          tester.getCenter(find.text(total)).dy,
          closeTo(tester.getCenter(day).dy, 1),
        );
        expect(
          tester.getTopLeft(find.text(total)).dx,
          greaterThan(tester.getTopRight(day).dx),
        );
        expect(textColor(row), color);
      }
      await tap(tester, find.text('All'));
      expect(find.text(r'Income +$30.01'), findsOneWidget);
      expect(find.text(r'Expense -$4.80'), findsOneWidget);
      expect(repository.streams, hasLength(1));
    },
  );

  testWidgets(
    'rounded tabs share one stream and filter historical categories by type',
    (tester) async {
      final unused = Category(
        id: 'unused',
        name: 'Never assigned',
        type: TransactionType.expense,
        iconKey: 'tag',
        isDefault: false,
        isActive: false,
      );
      await openHistory(tester, rows: [income, expense, meal]);
      categories.currentStream.add([food, salary, retired, unused]);
      await tester.pumpAndSettle();
      final controller = Get.find<TransactionController>();
      final bar = tester.widget<TabBar>(find.byType(TabBar));
      expect(bar.tabs, hasLength(3));
      expect(
        (bar.indicator as BoxDecoration).borderRadius,
        BorderRadius.circular(12),
      );
      await tap(tester, find.text('Expense'));
      await tap(tester, filters);
      expect(categoryChip(salary), findsNothing);
      expect(categoryChip(unused), findsNothing);
      expect(categoryChip(retired), findsOneWidget);
      expect(categoryChip(food), findsOneWidget);
      await tap(tester, categoryChip(retired));
      await tap(tester, find.text('Apply'));
      expect(tile(expense), findsOneWidget);
      expect(tile(meal), findsNothing);
      expect(tile(income), findsNothing);
      expect(find.text(r'$4.30'), findsOneWidget);
      expect(find.text(r'Income $0.00'), findsNothing);

      await tap(tester, filters);
      await tap(tester, categoryChip(food));
      await tap(tester, find.text('Apply'));
      expect(find.text(r'$4.80'), findsOneWidget);
      await tap(tester, find.text('Income'));
      expect(tile(income), findsOneWidget);
      await tap(tester, filters);
      expect(categoryChip(salary), findsOneWidget);
      expect(categoryChip(food), findsNothing);
      expect(categoryChip(retired), findsNothing);
      await tap(tester, find.text('Cancel'));
      expect(Get.find<TransactionController>(), same(controller));
      expect(controller.transactions, hasLength(3));
      expect(repository.streams, hasLength(1));
    },
  );

  testWidgets(
    'inclusive dates and category IDs combine before grouping and summing',
    (tester) async {
      final firstDay = DateTime(2023, 12, 31);
      final first = Transaction(
        id: 'first',
        accountId: 'cash',
        type: TransactionType.income,
        amount: Decimal.parse('2.01'),
        categoryId: salary.id,
        date: firstDay,
      );
      final outside = Transaction(
        id: 'outside',
        accountId: 'cash',
        type: TransactionType.expense,
        amount: Decimal.parse('3.00'),
        categoryId: retired.id,
        date: DateTime(2024, 3, 1),
      );
      await openHistory(tester, rows: [income, expense, meal, outside, first]);
      await tap(tester, filters);
      await chooseDay(tester, 'Start date', firstDay);
      await chooseDay(tester, 'End date', income.date);
      await tap(tester, categoryChip(retired));
      await tap(tester, categoryChip(salary));
      await tap(tester, find.text('Apply'));
      expect(tile(outside), findsNothing);
      expect(tile(meal), findsNothing);
      expect(tile(income), findsOneWidget);
      expect(tile(expense), findsOneWidget);
      expect(tile(first), findsOneWidget);
      expect(find.text(r'Expense -$4.30'), findsOneWidget);
      expect(find.text(r'Income +$30.01'), findsOneWidget);
      expect(find.text(r'Income +$2.01'), findsOneWidget);
      await tap(tester, filters);
      await tap(tester, categoryChip(salary));
      await tap(tester, find.text('Cancel'));
      expect(tile(income), findsOneWidget);
      await tap(tester, filters);
      await tap(tester, find.text('Clear'));
      expect(find.text('Start date'), findsOneWidget);
      expect(find.text('End date'), findsOneWidget);
      expect(
        tester.widget<FilterChip>(categoryChip(retired)).selected,
        isFalse,
      );
      expect(tester.widget<FilterChip>(categoryChip(salary)).selected, isFalse);
      await tap(tester, find.text('Cancel'));
      expect(find.text('Filter transactions'), findsNothing);
      expect(tile(outside), findsNothing);
      expect(tile(meal), findsNothing);
      expect(tile(income), findsOneWidget);

      await tap(tester, filters);
      expect(find.textContaining('Start date:'), findsOneWidget);
      expect(find.textContaining('End date:'), findsOneWidget);
      expect(tester.widget<FilterChip>(categoryChip(retired)).selected, isTrue);
      expect(tester.widget<FilterChip>(categoryChip(salary)).selected, isTrue);
      await tap(tester, find.text('Clear'));
      await tap(tester, find.text('Apply'));
      expect(find.text('Filter transactions'), findsNothing);
      expect(tile(outside), findsOneWidget);
      expect(tile(meal), findsOneWidget);
      expect(repository.streams, hasLength(1));
    },
  );

  testWidgets(
    'invalid ranges cannot apply and same-day filters include the full day',
    (tester) async {
      await openHistory(tester, rows: [income, expense]);
      await tap(tester, filters);
      await chooseDay(tester, 'Start date', income.date);
      await chooseDay(tester, 'End date', DateTime(2024, 2, 28));
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Apply'))
            .onPressed,
        isNull,
      );
      await tap(tester, find.byTooltip('Clear End date'));
      await chooseDay(tester, 'End date', income.date);
      await tap(tester, find.text('Apply'));
      expect(tile(income), findsOneWidget);
      expect(tile(expense), findsOneWidget);
      repository.emitHistory([meal]);
      await tester.pumpAndSettle();
      expect(tile(meal), findsOneWidget);
      await tap(tester, filters);
      await tap(tester, find.byTooltip('Clear Start date'));
      await chooseDay(tester, 'Start date', DateTime(2024, 1, 1));
      await tap(tester, find.byTooltip('Clear End date'));
      await chooseDay(tester, 'End date', DateTime(2024, 1, 31));
      await tap(tester, find.text('Apply'));
      expect(find.text('No matching transactions'), findsOneWidget);
      await tap(tester, find.text('Clear filters'));
      expect(tile(meal), findsOneWidget);
    },
  );

  testWidgets(
    'a tile opens live Details for its ID and returns to the same tab',
    (tester) async {
      await openHistory(tester, rows: [income, expense, meal]);
      await tap(tester, find.text('Expense'));
      await tap(tester, filters);
      await tap(tester, categoryChip(retired));
      await tap(tester, find.text('Apply'));
      expect(tile(meal), findsNothing);
      expect(
        tester.getTopRight(find.text(r'-$4.30')).dx,
        greaterThan(tester.getTopRight(find.text(retired.name)).dx),
      );
      await tap(tester, tile(expense));
      expect(Get.currentRoute, AppRoutes.transactionDetails);
      expect(find.text('Transaction Details'), findsOneWidget);
      expect(find.text(expense.note!), findsOneWidget);
      expect(find.text(retired.name), findsOneWidget);
      expect(find.text(r'-$4.30'), findsOneWidget);
      expect(find.text('Salary'), findsNothing);
      repository.emitHistory([income, meal]);
      await tester.pumpAndSettle();
      expect(find.text('Transaction not found'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('No matching transactions'), findsOneWidget);
      await tap(tester, find.text('Clear filters'));
      expect(tile(meal), findsOneWidget);
      expect(tile(income), findsNothing);
      expect(repository.streams, hasLength(1));
    },
  );

  testWidgets('tiles and filters fit a narrow dark screen with long values', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final large = Transaction(
      id: 'large',
      accountId: 'cash',
      type: TransactionType.income,
      categoryId: income.categoryId,
      amount: Decimal.parse('999999999.99'),
      date: income.date,
      note: 'x' * 200,
    );
    await openHistory(tester, rows: [large, expense]);
    Get.changeTheme(ThemeData.dark(useMaterial3: true));
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(tile(large))).brightness, Brightness.dark);
    expect(find.text(r'+$999999999.99'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tap(tester, filters);
    await tap(tester, categoryChip(retired));
    await tap(tester, find.text('Apply'));
    expect(tile(large), findsNothing);
    expect(tile(expense), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a single date boundary stays inclusive after a tab swipe', (
    tester,
  ) async {
    await openHistory(tester, rows: [income, expense]);
    await tap(tester, filters);
    await chooseDay(tester, 'Start date', expense.date);
    await tap(tester, categoryChip(retired));
    await tap(tester, find.text('Apply'));
    expect(tile(income), findsNothing);
    await tester.fling(find.byType(TabBarView), const Offset(-600, 0), 1500);
    await tester.pumpAndSettle();
    expect(tile(income), findsOneWidget);
    await tap(tester, filters);
    expect(find.textContaining('Start date:'), findsOneWidget);
    expect(find.text('End date'), findsOneWidget);
    expect(categoryChip(retired), findsNothing);
    await tap(tester, find.text('Clear'));
    expect(find.text('Start date'), findsOneWidget);
    await tap(tester, find.text('Apply'));
    expect(tile(income), findsOneWidget);
    expect(tile(expense), findsNothing);
    expect(repository.streams, hasLength(1));
  });

  testWidgets('past months and years can be saved from the Add date picker', (
    tester,
  ) async {
    await openForm(tester);
    await fillExpense(tester);
    await tap(tester, find.byKey(const Key('expense.date')));
    final picker = tester.widget<DatePickerDialog>(
      find.byType(DatePickerDialog),
    );
    final today = DateTime.now();
    expect(DateUtils.isSameDay(picker.lastDate, today), isTrue);
    expect(picker.firstDate.isBefore(DateTime(today.year - 1)), isTrue);
    await tap(tester, find.byTooltip('Previous month'));
    await tap(tester, find.byTooltip('Switch to input'));
    final input = find.descendant(
      of: find.byType(DatePickerDialog),
      matching: find.byType(TextField),
    );
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    await tester.enterText(input, DateFormat('MM/dd/yyyy').format(tomorrow));
    await tap(tester, find.text('OK'));
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.enterText(input, '02/29/2024');
    await tap(tester, find.text('OK'));
    await tap(tester, save);
    expect(repository.adds.single.date, DateTime(2024, 2, 29));
  });

  testWidgets(
    'Transactions replaces Dashboard and supports loading, retry and empty states',
    (tester) async {
      await openHistory(tester, rows: null);
      expect(find.text('Dashboard'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      repository.history.addError(failure);
      await tester.pumpAndSettle();
      expect(find.text('Retry'), findsOneWidget);
      expect(Get.find<TransactionController>().error.value, isNotNull);
      await tester.tap(find.widgetWithText(TextButton, 'Retry'));
      await tester.pump();
      expect(Get.find<TransactionController>().isLoading.value, isTrue);
      expect(repository.streams, hasLength(2));
      repository.emitHistory([]);
      await tester.pumpAndSettle();
      expect(find.text('No transactions yet'), findsOneWidget);
      repository.emitHistory([income]);
      await tester.pumpAndSettle();
      await tap(tester, find.text('Expense'));
      expect(find.text('No matching transactions'), findsOneWidget);
      await tap(tester, find.text('All'));
      expect(find.text('Salary'), findsOneWidget);
    },
  );

  testWidgets(
    'groups by local day with exact filtered totals and live historical labels',
    (tester) async {
      final older = Transaction(
        id: 'old-meal',
        type: TransactionType.expense,
        accountId: 'cash',
        categoryId: 'food',
        amount: Decimal.parse('0.10'),
        date: DateTime(2024, 1, 1),
      );
      await openHistory(tester, rows: [older, expense, income]);
      final latest = find.text(DateFormat.yMMMd('en_US').format(income.date));
      final earlier = find.text(DateFormat.yMMMd('en_US').format(older.date));
      expect(latest, findsOneWidget);
      expect(
        tester.getTopLeft(latest).dy,
        lessThan(tester.getTopLeft(earlier).dy),
      );
      expect(find.text('Old books'), findsOneWidget);
      expect(find.text('Library'), findsOneWidget);
      expect(find.text(r'+$30.01'), findsOneWidget);
      expect(find.text(r'-$4.30'), findsOneWidget);
      expect(find.text(r'Income +$30.01'), findsOneWidget);
      expect(find.text(r'Expense -$4.30'), findsOneWidget);
      categories.currentStream.add([
        food,
        salary,
        Category(
          id: retired.id,
          name: 'Used books',
          type: retired.type,
          iconKey: retired.iconKey,
          isDefault: false,
          isActive: false,
        ),
      ]);
      await tester.pumpAndSettle();
      expect(find.text('Used books'), findsOneWidget);
      expect(find.text('Old books'), findsNothing);
      await tap(tester, find.text('Income'));
      expect(find.text(r'$30.01'), findsOneWidget);
      expect(find.text(r'Expense $0.00'), findsNothing);
      expect(find.text('Used books'), findsNothing);
      expect(earlier, findsNothing);
      await tap(tester, find.text('Expense'));
      expect(find.text(r'$4.30'), findsOneWidget);
      expect(find.text(r'$0.10'), findsOneWidget);
      expect(find.text(r'Income $0.00'), findsNothing);
      expect(find.text('Salary'), findsNothing);
      repository.emitHistory([income]);
      await tester.pumpAndSettle();
      expect(find.text('No matching transactions'), findsOneWidget);
      expect(repository.streams, hasLength(1));
    },
  );

  testWidgets(
    'type change clears assignment, validates USD and saves one Cash income',
    (tester) async {
      await openForm(tester);
      expect(find.text('Old books'), findsNothing);
      expect(find.text('Salary'), findsNothing);
      await tap(tester, find.text('Food'));
      await tap(tester, find.text('Income'));
      expect(find.text('Food'), findsNothing);
      await tester.enterText(amount, '1.234');
      await tap(tester, save);
      expect(find.text('Choose a category.'), findsOneWidget);
      expect(repository.adds, isEmpty);
      await tap(tester, find.text('Salary'));
      for (final invalid in ['0', '-2', '1000000000', '12.345']) {
        await tester.enterText(amount, invalid);
        await tap(tester, save);
        expect(repository.adds, isEmpty);
      }
      await tester.enterText(amount, '0.01');
      await tap(tester, save);
      final saved = repository.adds.single;
      expect(saved.accountId, 'cash');
      expect(saved.type, TransactionType.income);
      expect(saved.categoryId, 'salary');
      expect(saved.amount, Decimal.parse('0.01'));
      expect(saved.note, isNull);
      expect(DateUtils.isSameDay(saved.date, DateTime.now()), isTrue);
      expect(Get.currentRoute, AppRoutes.home);
      expect(find.text('Transaction saved'), findsOneWidget);
      expect(find.text(r'+$0.01'), findsOneWidget);
    },
  );

  testWidgets(
    'date picker ends today and a deactivated selection cannot be saved',
    (tester) async {
      await openForm(tester);
      await fillExpense(tester);
      await tap(tester, find.byKey(const Key('expense.date')));
      final picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(DateUtils.isSameDay(picker.lastDate, DateTime.now()), isTrue);
      await tap(tester, find.text('Cancel').last);
      categories.currentStream.add([salary, retired]);
      await tester.pumpAndSettle();
      expect(find.text('Food'), findsNothing);
      await tap(tester, save);
      expect(repository.adds, isEmpty);
    },
  );

  testWidgets(
    'storage failure preserves the draft and ID while retry prevents duplicates',
    (tester) async {
      await openForm(tester);
      await fillExpense(tester);
      repository.failure = failure;
      await tap(tester, save);
      expect(find.textContaining('retry'), findsOneWidget);
      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('12.50'), findsOneWidget);
      expect(Get.currentRoute, AppRoutes.addTransaction);
      repository.failure = null;
      final gate = repository.gate = Completer<TransactionWriteResult>();
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.tap(save);
      await tester.pump();
      expect(repository.adds, hasLength(2));
      expect(repository.adds.first.id, repository.adds.last.id);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byKey(const Key('transaction.amount')), findsOneWidget);
      gate.complete(TransactionSaved(repository.adds.last));
      await tester.pumpAndSettle();
      expect(find.text('Transaction saved'), findsOneWidget);
    },
  );

  testWidgets('a stale dialog cannot approve or dismiss a newer request', (
    tester,
  ) async {
    await openForm(tester);
    await fillExpense(tester);
    repository.warn = true;
    await tap(tester, save);
    final controller = Get.find<TransactionController>();
    final first = repository.requests.single;
    controller.cancelConfirmation(first);
    final next = await controller.addTransaction(repository.adds.single);
    expect(next, isNot(same(first)));
    await tap(tester, find.text('Confirm'));
    expect(repository.approvals, isEmpty);
    expect(controller.pendingConfirmation.value, same(next));
    expect(Get.currentRoute, AppRoutes.addTransaction);
    controller.cancelConfirmation(repository.requests.last);
  });

  testWidgets('rejecting the warning writes nothing and retains input', (
    tester,
  ) async {
    await openForm(tester);
    await fillExpense(tester);
    repository.warn = true;
    await tap(tester, save);
    expect(find.text('Negative Cash balance'), findsOneWidget);
    expect(find.textContaining(r'-$12.50'), findsOneWidget);
    await tap(tester, find.text('Cancel').last);
    expect(Get.find<TransactionController>().pendingConfirmation.value, isNull);
    expect(repository.approvals, isEmpty);
    expect(find.text('Lunch'), findsOneWidget);
    await tap(tester, save);
    expect(repository.adds.first.id, repository.adds.last.id);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(Get.find<TransactionController>().pendingConfirmation.value, isNull);
    expect(repository.approvals, isEmpty);
    await tap(tester, find.text('Cancel'));
    expect(Get.currentRoute, AppRoutes.home);
  });

  testWidgets('renewed warning requires fresh approval of each exact request', (
    tester,
  ) async {
    await openForm(tester);
    await fillExpense(tester);
    repository.warn = true;
    repository.renew = true;
    await tap(tester, save);
    await tap(tester, find.text('Confirm'));
    expect(repository.approvals.single, same(repository.requests.first));
    expect(find.textContaining(r'-$15.50'), findsOneWidget);
    expect(find.text('Transaction saved'), findsNothing);
    await tap(tester, find.text('Confirm'));
    expect(repository.approvals.last, same(repository.requests.last));
    expect(repository.approvals, hasLength(2));
    expect(repository.adds, hasLength(1));
    expect(find.text('Transaction saved'), findsOneWidget);
    expect(find.text('Lunch'), findsOneWidget);
  });

  testWidgets(
    'confirmation failure allows editing and a fresh preview before retry',
    (tester) async {
      await openForm(tester);
      await fillExpense(tester);
      repository.warn = true;
      await tap(tester, save);
      repository.failure = failure;
      await tap(tester, find.text('Confirm'));
      expect(find.textContaining('retry'), findsOneWidget);
      expect(
        Get.find<TransactionController>().pendingConfirmation.value,
        isNull,
      );
      expect(find.text('Lunch'), findsOneWidget);
      repository.failure = null;
      await tester.enterText(note, 'Updated lunch');
      await tap(tester, save);
      expect(repository.adds.first.id, repository.adds.last.id);
      expect(repository.adds.last.note, 'Updated lunch');
      await tap(tester, find.text('Confirm'));
      expect(find.text('Transaction saved'), findsOneWidget);
    },
  );
}

class _Transactions extends FakeTransactionRepository {
  _Transactions() : super(failFirstRead: false);

  final streams = <StreamController<List<Transaction>>>[];
  StreamController<List<Transaction>> get history => streams.last;
  final adds = <Transaction>[];
  List<Transaction> _rows = const [];

  void emitHistory(List<Transaction> rows) {
    _rows = rows;
    history.add(rows);
  }

  TransactionSaved _commit(Transaction transaction, {bool deleting = false}) {
    emitHistory([
      for (final row in _rows)
        if (row.id != transaction.id) row,
      if (!deleting) transaction,
    ]);
    return TransactionSaved(transaction);
  }

  final edits = <Transaction>[];
  final deletedIds = <String>[];
  final outcomes = <TransactionWriteResult>[];
  int cashReads = 0;

  @override
  Future<CashLifetimeTotals?> getCashLifetimeTotals() {
    cashReads++;
    return super.getCashLifetimeTotals();
  }

  @override
  Future<TransactionWriteResult> updateTransaction(Transaction entry) async {
    edits.add(entry);
    if (failure != null) throw failure!;
    if (outcomes.isNotEmpty) return outcomes.removeAt(0);
    return _commit(entry);
  }

  @override
  Future<TransactionWriteResult> deleteTransaction(String id) async {
    deletedIds.add(id);
    return outcomes.removeAt(0);
  }

  final requests = <TransactionConfirmationRequired>[];
  final approvals = <TransactionConfirmationRequired>[];
  bool warn = false;
  bool renew = false;
  RepositoryException? failure;
  Completer<TransactionWriteResult>? gate;

  @override
  Stream<List<Transaction>> watchTransactions() {
    // Finish cleanup in the widget test's async zone, as a watched query does.
    final stream = StreamController<List<Transaction>>(onCancel: () async {});
    streams.add(stream);
    return stream.stream;
  }

  @override
  Future<TransactionWriteResult> addTransaction(Transaction entry) async {
    adds.add(entry);
    if (failure != null) throw failure!;
    if (gate != null) return gate!.future;
    if (warn) return _preview(entry, 0, -1250);
    return _commit(entry);
  }

  TransactionConfirmationRequired _preview(
    Transaction entry,
    int current,
    int projected,
  ) {
    final request = TransactionConfirmationRequired(
      previous: null,
      proposed: entry,
      current: Decimal.fromInt(current),
      projected: Decimal.fromInt(projected).shift(-2),
    );
    requests.add(request);
    return request;
  }

  @override
  Future<TransactionWriteResult> confirmTransaction(
    TransactionConfirmationRequired request,
  ) async {
    approvals.add(request);
    if (failure != null) throw failure!;
    if (outcomes.isNotEmpty) {
      final outcome = outcomes.removeAt(0);
      if (outcome is TransactionSaved) {
        return _commit(outcome.transaction, deleting: request.proposed == null);
      }
      return outcome;
    }
    final entry = request.proposed!;
    if (renew && approvals.length == 1) return _preview(entry, -3, -1550);
    return _commit(entry);
  }
}
