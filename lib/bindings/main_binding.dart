// ignore_for_file: avoid_print

import 'package:get/get.dart';

import '../controllers/cash_balance_controller.dart';
import '../controllers/category_controller.dart';
import '../controllers/expense_controller.dart';
import '../controllers/main_navigation_controller.dart';
import '../controllers/transaction_controller.dart';
import '../repositories/contracts/account_repository.dart';
import '../repositories/contracts/transaction_repository.dart';
import '../services/hive_service.dart';

import '../controllers/typed_category_controller.dart';
import '../repositories/contracts/category_repository.dart';

// This binding registers the controllers needed by the main application screens.
class MainBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<CashBalanceController>()) {
      Get.lazyPut<CashBalanceController>(
        () => CashBalanceController(
          Get.find<AccountRepository>(),
          Get.find<TransactionRepository>(),
        ),
      );
    }

    if (!Get.isRegistered<TransactionController>()) {
      Get.lazyPut<TransactionController>(
        () => TransactionController(Get.find<TransactionRepository>()),
      );
    }

    if (!Get.isRegistered<ExpenseController>()) {
      Get.lazyPut<ExpenseController>(
        () => ExpenseController(Get.find<HiveService>()),
      );
    }
    if (!Get.isRegistered<CategoryController>()) {
      Get.lazyPut<CategoryController>(
        () => CategoryController(
          Get.find<HiveService>(),
          Get.find<ExpenseController>(),
        ),
      );
    }

    // Register the SQLite-based category controller if it is not registered yet.
    if (!Get.isRegistered<TypedCategoryController>()) {
      // Get.lazyPut registers a factory that creates the controller on the
      // first Get.find<TypedCategoryController>() call.
      Get.lazyPut<TypedCategoryController>(
        () => TypedCategoryController(
          // Retrieve the repository registered by DriftRepositoryBinding
          // and inject it through the controller's constructor.
          Get.find<CategoryRepository>(),
        ),
      );
    }
    if (!Get.isRegistered<MainNavigationController>()) {
      Get.lazyPut<MainNavigationController>(MainNavigationController.new);
    }
  }
}
