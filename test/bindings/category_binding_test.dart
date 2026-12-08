import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:violet_expense_tracker/bindings/app_binding.dart';
import 'package:violet_expense_tracker/bindings/drift_repository_binding.dart';
import 'package:violet_expense_tracker/bindings/main_binding.dart';
import 'package:violet_expense_tracker/controllers/category_controller.dart';
import 'package:violet_expense_tracker/controllers/expense_controller.dart';
import 'package:violet_expense_tracker/controllers/settings_controller.dart';
import 'package:violet_expense_tracker/models/category.dart';
import 'package:violet_expense_tracker/models/expense.dart';
import 'package:violet_expense_tracker/routes/app_pages.dart';
import 'package:violet_expense_tracker/routes/app_routes.dart';
import 'package:violet_expense_tracker/services/hive_service.dart';

void main() {
  tearDown(Get.reset);

  test('Home route binds the shared main feature controllers', () {
    final homeRoute = AppPages.routes.singleWhere(
      (route) => route.name == AppRoutes.home,
    );

    expect(homeRoute.binding.runtimeType, MainBinding);
  });

  test(
    'CategoryController reuses the app HiveService and ExpenseController',
    () async {
      final hiveService = _FakeHiveService();
      final drift = await DriftRepositoryBinding.initialize(
        executor: NativeDatabase.memory(),
      );
      addTearDown(drift.database.close);
      AppBinding(
        hiveService,
        SettingsController(hiveService),
        drift,
      ).dependencies();
      MainBinding().dependencies();
      Get.find<ExpenseController>();

      final categoryController = Get.find<CategoryController>();
      final expenseController = Get.find<ExpenseController>();
      while (categoryController.isLoading.value ||
          expenseController.isLoading.value) {
        await Future<void>.delayed(Duration.zero);
      }

      expect(Get.find<HiveService>(), same(hiveService));
      expect(categoryController.categories, hasLength(4));
      expect(expenseController.expenses, hasLength(1));
    },
  );
}

class _FakeHiveService extends HiveService {
  @override
  Future<List<Category>> getAllCategories() async {
    return HiveService.defaultCategories;
  }

  @override
  Future<List<Expense>> getAllExpenses() async {
    return <Expense>[
      Expense(
        id: 'expense-1',
        amount: 12,
        categoryId: 'food',
        date: DateTime(2026, 1, 1),
      ),
    ];
  }
}
