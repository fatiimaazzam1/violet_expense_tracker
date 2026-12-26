import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../controllers/transaction_controller.dart';
import '../controllers/typed_category_controller.dart';
import '../domain/models/category.dart';
import '../domain/models/transaction.dart';
import '../domain/models/transaction_type.dart';
import '../domain/money/usd_amount.dart';
import '../routes/app_routes.dart';
import '../widgets/rounded_tab_bar.dart';
import '../widgets/transactions/transaction_filter_dialog.dart';
import '../widgets/transactions/transaction_tile.dart';

class TransactionsView extends GetView<TransactionController> {
  const TransactionsView({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: _History(
        history: controller,
        categories: Get.find<TypedCategoryController>(),
      ),
    );
  }
}

class _History extends StatefulWidget {
  const _History({required this.history, required this.categories});

  final TransactionController history;
  final TypedCategoryController categories;

  @override
  State<_History> createState() => _HistoryState();
}

class _HistoryState extends State<_History> {
  static const _types = [null, TransactionType.income, TransactionType.expense];
  TransactionFilters _filters = const TransactionFilters();
  TabController? _tabs;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tabs = DefaultTabController.of(context);
    if (_tabs == tabs) return;
    _tabs?.removeListener(_onTabChanged);
    _tabs = tabs..addListener(_onTabChanged);
  }

  @override
  void dispose() {
    _tabs?.removeListener(_onTabChanged);
    super.dispose();
  }

  // A swipe and a tap must both drop incompatible category assignments.
  // Keep the date boundaries when changing tabs.
  void _onTabChanged() {
    final type = _types[_tabs!.index];
    if (type == null || _filters.categoryIds.isEmpty) return;
    final matching = {
      for (final category in widget.categories.categories)
        if (category.type == type && _filters.categoryIds.contains(category.id))
          category.id,
    };
    if (matching.length == _filters.categoryIds.length) return;
    setState(() {
      _filters = TransactionFilters(
        categoryIds: matching,
        start: _filters.start,
        end: _filters.end,
      );
    });
  }

  Future<void> _openFilters() async {
    final type = _types[_tabs!.index];
    final historicalIds = {
      for (final entry in widget.history.transactions) entry.categoryId,
    };
    final options = widget.categories.categories.where((category) {
      return (type == null || category.type == type) &&
          (category.isActive || historicalIds.contains(category.id));
    }).toList();

    final result = await showDialog<TransactionFilters>(
      context: context,
      builder: (context) =>
          TransactionFilterDialog(categories: options, initial: _filters),
    );
    if (mounted && result != null) setState(() => _filters = result);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Transactions',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                key: const Key('transactions.filters'),
                tooltip: 'Filter transactions',
                onPressed: _openFilters,
                icon: Badge(
                  isLabelVisible: _filters.isActive,
                  child: const Icon(Icons.filter_list),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const RoundedTabBar(
            tabs: [
              Tab(text: 'All'),
              Tab(text: 'Income'),
              Tab(text: 'Expense'),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(child: Obx(_buildHistory)),
        ],
      ),
    );
  }

  Widget _buildHistory() {
    final history = widget.history;
    final categories = widget.categories;
    if (history.isLoading.value || categories.isLoading.value) {
      return const Center(
        child: CircularProgressIndicator(
          semanticsLabel: 'Loading transactions',
        ),
      );
    }
    final error = history.error.value ?? categories.error.value;
    if (error != null) {
      return _HistoryMessage(
        icon: Icons.error_outline,
        title: error,
        retry: history.error.value != null ? history.retry : categories.retry,
      );
    }
    if (history.transactions.isEmpty) {
      return const _HistoryMessage(
        icon: Icons.receipt_long_outlined,
        title: 'No transactions yet',
        hint: 'Tap Add Transaction to record your first income or expense.',
      );
    }

    // All tabs use the same watched list and category identities.
    final entries = history.transactions;
    final labels = {
      for (final category in categories.categories) category.id: category,
    };
    return TabBarView(
      children: [
        for (final type in _types)
          _HistoryList(
            type: type,
            entries: entries,
            labels: labels,
            filters: _filters,
            clearFilters: () =>
                setState(() => _filters = const TransactionFilters()),
          ),
      ],
    );
  }
}

class _HistoryList extends StatelessWidget {
  const _HistoryList({
    required this.type,
    required this.entries,
    required this.labels,
    required this.filters,
    required this.clearFilters,
  });

  final TransactionType? type;
  final List<Transaction> entries;
  final Map<String, Category> labels;
  final TransactionFilters filters;
  final VoidCallback clearFilters;

  @override
  Widget build(BuildContext context) {
    final groups = <DateTime, List<Transaction>>{};
    for (final entry in entries) {
      if (type != null && type != entry.type) continue;
      if (filters.categoryIds.isNotEmpty &&
          !filters.categoryIds.contains(entry.categoryId)) {
        continue;
      }
      final day = DateUtils.dateOnly(entry.date.toLocal());
      if (!filters.includesDay(day)) continue;
      (groups[day] ??= []).add(entry);
    }

    if (groups.isEmpty) {
      return _HistoryMessage(
        icon: Icons.filter_list_off,
        title: 'No matching transactions',
        hint: filters.isActive ? null : 'Select All to see your full history.',
        onClear: filters.isActive ? clearFilters : null,
      );
    }

    final days = groups.keys.toList()..sort((a, b) => b.compareTo(a));
    return ListView.builder(
      key: ValueKey((type, filters)),
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: days.length,
      itemBuilder: (context, index) {
        final day = days[index];
        return _DaySection(
          day: day,
          type: type,
          entries: groups[day]!,
          labels: labels,
        );
      },
    );
  }
}

class _HistoryMessage extends StatelessWidget {
  const _HistoryMessage({
    required this.icon,
    required this.title,
    this.hint,
    this.retry,
    this.onClear,
  });

  final IconData icon;
  final String title;
  final String? hint;
  final VoidCallback? retry;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 72),
        child: Column(
          children: [
            Icon(icon, size: 42, color: theme.colorScheme.primary),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            if (hint != null) Text(hint!, textAlign: TextAlign.center),
            if (onClear != null)
              TextButton(
                onPressed: onClear,
                child: const Text('Clear filters'),
              ),
            if (retry != null)
              TextButton(onPressed: retry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

class _DaySection extends StatelessWidget {
  const _DaySection({
    required this.day,
    required this.type,
    required this.entries,
    required this.labels,
  });

  final DateTime day;
  final TransactionType? type;
  final List<Transaction> entries;
  final Map<String, Category> labels;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final amountStyle = theme.textTheme.titleSmall?.copyWith(
      fontWeight: FontWeight.bold,
    );
    var income = Decimal.zero;
    var expense = Decimal.zero;
    for (final entry in entries) {
      if (entry.type == TransactionType.income) {
        income += entry.amount;
      } else {
        expense += entry.amount;
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 4,
              children: [
                Text(
                  DateFormat.yMMMd('en_US').format(day),
                  style: theme.textTheme.titleMedium,
                ),
                if (type != null)
                  Text(
                    UsdAmount.format(
                      type == TransactionType.income ? income : expense,
                    ),
                    style: amountStyle?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          if (type == null) ...[
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                Text(
                  'Income ${income == Decimal.zero ? '' : '+'}${UsdAmount.format(income)}',
                  style: amountStyle?.copyWith(
                    color: TransactionAmount.colorFor(
                      theme,
                      TransactionType.income,
                    ),
                  ),
                ),
                Text(
                  'Expense ${UsdAmount.format(-expense)}',
                  style: amountStyle?.copyWith(
                    color: TransactionAmount.colorFor(
                      theme,
                      TransactionType.expense,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          for (final entry in entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: TransactionTile(
                key: ValueKey('transaction.${entry.id}'),
                transaction: entry,
                category: labels[entry.categoryId],
                onTap: () => Get.toNamed<void>(
                  AppRoutes.transactionDetails,
                  arguments: entry.id,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
