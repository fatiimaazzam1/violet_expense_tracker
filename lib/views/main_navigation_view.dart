import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/cash_balance_controller.dart';
import '../controllers/main_navigation_controller.dart';
import '../routes/app_routes.dart';
import 'categories_view.dart';
import 'home_view.dart';
import 'settings_view.dart';
import 'transactions_view.dart';

class MainNavigationView extends GetView<MainNavigationController> {
  const MainNavigationView({super.key});

  Future<void> _addTransaction(BuildContext context) async {
    final saved = await Get.toNamed<dynamic>(AppRoutes.addTransaction);
    if (saved != true || !context.mounted) return;
    controller.selectTab(1);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Transaction saved')));
    // Refresh the existing one-time Cash card after a committed save.
    await Get.find<CashBalanceController>().loadCashBalance();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final selectedIndex = controller.selectedIndex.value;
      return Scaffold(
        body: SafeArea(
          child: IndexedStack(
            index: selectedIndex,
            children: [
              HomeView(onAddTransaction: () => _addTransaction(context)),
              const TransactionsView(),
              const CategoriesView(),
              const SettingsView(),
            ],
          ),
        ),
        floatingActionButton: selectedIndex == 0 || selectedIndex == 1
            ? FloatingActionButton.extended(
                key: const Key('addTransaction'),
                onPressed: () => _addTransaction(context),
                icon: const Icon(Icons.add),
                label: const Text('Add Transaction'),
              )
            : null,
        bottomNavigationBar: NavigationBar(
          selectedIndex: selectedIndex,
          onDestinationSelected: controller.selectTab,
          destinations: const <NavigationDestination>[
            NavigationDestination(
              key: Key('navigation.home'),
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home',
            ),
            NavigationDestination(
              key: Key('navigation.transactions'),
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: 'Transactions',
            ),
            NavigationDestination(
              key: Key('navigation.categories'),
              icon: Icon(Icons.sell_outlined),
              selectedIcon: Icon(Icons.sell),
              label: 'Categories',
            ),
            NavigationDestination(
              key: Key('navigation.settings'),
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: 'Settings',
            ),
          ],
        ),
      );
    });
  }
}
