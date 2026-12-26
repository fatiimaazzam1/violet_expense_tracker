import 'package:get/get.dart';

import '../bindings/main_binding.dart';
import '../bindings/onboarding_binding.dart';
import '../bindings/expense_form_binding.dart';
import '../controllers/expense_form_controller.dart';
import '../views/expense_details_view.dart';
import '../views/expense_form_view.dart';
import '../views/main_navigation_view.dart';
import '../views/transaction_details_view.dart';
import '../views/transaction_form_view.dart';
import '../views/onboarding_view.dart';
import 'app_routes.dart';

// Connects routes to views and any associated bindings.
// Route-level dependency injection.
class AppPages {
  static final List<GetPage<dynamic>> routes = <GetPage<dynamic>>[
    GetPage<dynamic>(
      name: AppRoutes.home,
      page: () => const MainNavigationView(),
      binding: MainBinding(),
    ),
    GetPage<dynamic>(
      name: AppRoutes.welcome,
      page: () => const WelcomeView(),
      binding: OnboardingBinding(),
    ),
    GetPage<dynamic>(
      name: AppRoutes.addTransaction,
      page: () => const TransactionFormView(),
    ),
    GetPage<dynamic>(
      name: AppRoutes.editTransaction,
      page: () {
        final id = Get.arguments;
        return TransactionFormView.edit(id: id is String ? id : '');
      },
    ),
    GetPage<dynamic>(
      name: AppRoutes.transactionDetails,
      page: () {
        final id = Get.arguments;
        return TransactionDetailsView(transactionId: id is String ? id : null);
      },
    ),
    GetPage<dynamic>(
      name: AppRoutes.addExpense,
      page: () => const ExpenseFormView(),
      binding: ExpenseFormBinding(mode: ExpenseFormMode.create),
    ),
    GetPage<dynamic>(
      name: AppRoutes.editExpense,
      page: () => const ExpenseFormView(),
      binding: ExpenseFormBinding(mode: ExpenseFormMode.edit),
    ),
    GetPage<dynamic>(
      name: AppRoutes.expenseDetails,
      page: () => const ExpenseDetailsView(),
    ),
  ];
}
