import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:violet_expense_tracker/controllers/settings_controller.dart';
import 'package:violet_expense_tracker/domain/models/category.dart';
import 'package:violet_expense_tracker/domain/models/transaction_type.dart';
import 'package:violet_expense_tracker/repositories/contracts/account_repository.dart';
import 'package:violet_expense_tracker/repositories/contracts/category_repository.dart';
import 'package:violet_expense_tracker/repositories/contracts/transaction_repository.dart';
import 'package:violet_expense_tracker/routes/app_pages.dart';
import 'package:violet_expense_tracker/routes/app_routes.dart';
import 'package:violet_expense_tracker/services/hive_service.dart';

import '../helpers/fake_account_repository.dart';
import '../helpers/fake_category_repository.dart';
import '../helpers/fake_hive_service.dart';
import '../helpers/fake_transaction_repository.dart';

void main() {
  setUp(Get.reset);
  tearDown(Get.reset);

  testWidgets('creates a custom category in the selected type', (tester) async {
    final repository = FakeCategoryRepository(emitInitialCategories: true);
    await _pumpApp(tester, repository);
    await _openCategories(tester);
    await tester.tap(find.text('Expense'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Books');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final category = repository.categories.single;
    expect(category.name, 'Books');
    expect(category.type, TransactionType.expense);
    expect(category.isActive, isTrue);
    expect(find.text('Books'), findsOneWidget);
  });

  testWidgets('protects defaults and deactivates custom categories softly', (
    tester,
  ) async {
    final repository = FakeCategoryRepository(
      categories: [
        _category(id: 'food', name: 'Food', isDefault: true, iconKey: 'food'),
        _category(id: 'books', name: 'Books', iconKey: 'tag'),
      ],
      emitInitialCategories: true,
    );
    await _pumpApp(tester, repository);
    await _openCategories(tester);
    await tester.tap(find.text('Expense'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Actions for Food'), findsNothing);
    expect(find.byTooltip('Actions for Books'), findsOneWidget);

    await tester.tap(find.byTooltip('Actions for Books'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deactivate'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deactivate').last);
    await tester.pumpAndSettle();

    final deactivated = await repository.findById('books');
    expect(deactivated, isNotNull);
    expect(deactivated!.id, 'books');
    expect(deactivated.name, 'Books');
    expect(deactivated.iconKey, 'tag');
    expect(deactivated.type, TransactionType.expense);
    expect(deactivated.isActive, isFalse);
    expect(find.text('Books'), findsNothing);
  });

  testWidgets('category creation validation stays visible', (tester) async {
    await _pumpApp(tester, FakeCategoryRepository(emitInitialCategories: true));
    await _openCategories(tester);
    await tester.tap(find.text('Expense'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Use 1 to 30 characters.'), findsOneWidget);
  });
}

Category _category({
  required String id,
  required String name,
  required String iconKey,
  bool isDefault = false,
}) {
  return Category(
    id: id,
    name: name,
    type: TransactionType.expense,
    iconKey: iconKey,
    isDefault: isDefault,
    isActive: true,
  );
}

Future<void> _pumpApp(
  WidgetTester tester,
  FakeCategoryRepository categoryRepository,
) async {
  await tester.pumpWidget(
    GetMaterialApp(
      initialBinding: _AppBinding(categoryRepository),
      initialRoute: AppRoutes.home,
      getPages: AppPages.routes,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openCategories(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('navigation.categories')));
  await tester.pumpAndSettle();
}

class _AppBinding extends Bindings {
  _AppBinding(this.categoryRepository);

  final FakeCategoryRepository categoryRepository;

  @override
  void dependencies() {
    final service = FakeHiveService();
    Get.put<HiveService>(service);
    Get.put<SettingsController>(SettingsController(service));
    Get.put<AccountRepository>(FakeAccountRepository(hasCash: true));
    Get.put<CategoryRepository>(categoryRepository);
    Get.put<TransactionRepository>(
      FakeTransactionRepository(failFirstRead: false),
    );
  }
}
