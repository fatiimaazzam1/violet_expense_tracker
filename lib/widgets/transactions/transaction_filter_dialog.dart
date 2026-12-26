import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/models/category.dart';
import '../../domain/models/transaction_type.dart';
import '../categories/category_icon.dart';
import 'transaction_date_picker.dart';

class TransactionFilters {
  const TransactionFilters({this.categoryIds = const {}, this.start, this.end});

  final Set<String> categoryIds;
  final DateTime? start;
  final DateTime? end;

  bool get isActive => categoryIds.isNotEmpty || start != null || end != null;

  bool includesDay(DateTime day) =>
      (start == null || !day.isBefore(start!)) &&
      (end == null || !day.isAfter(end!));
}

class TransactionFilterDialog extends StatefulWidget {
  const TransactionFilterDialog({
    required this.initial,
    required this.categories,
    super.key,
  });

  final TransactionFilters initial;
  final List<Category> categories;

  @override
  State<TransactionFilterDialog> createState() =>
      _TransactionFilterDialogState();
}

class _TransactionFilterDialogState extends State<TransactionFilterDialog> {
  late final _selected = {
    for (final category in widget.categories)
      if (widget.initial.categoryIds.contains(category.id)) category.id,
  };
  late DateTime? _start = widget.initial.start;
  late DateTime? _end = widget.initial.end;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final invalid = _start != null && _end != null && _start!.isAfter(_end!);
    return AlertDialog(
      title: const Text('Filter transactions'),
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      content: SizedBox(
        width: 400,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            _dateField('Start date', _start, (day) => _start = day),
            _dateField('End date', _end, (day) => _end = day),
            if (invalid)
              Text(
                'Start date must be on or before end date.',
                style: TextStyle(color: theme.colorScheme.error),
              ),
            for (final type in TransactionType.values)
              if (widget.categories.any(
                (category) => category.type == type,
              )) ...[
                const SizedBox(height: 16),
                Text(
                  type == TransactionType.income
                      ? 'Income categories'
                      : 'Expense categories',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final category in widget.categories)
                      if (category.type == type)
                        FilterChip(
                          key: ValueKey(
                            'transactions.filter.category.${category.id}',
                          ),
                          avatar: CategoryIcon(iconKey: category.iconKey),
                          label: Text(
                            category.isActive
                                ? category.name
                                : '${category.name} (inactive)',
                          ),
                          selected: _selected.contains(category.id),
                          onSelected: (selected) => setState(() {
                            if (selected) {
                              _selected.add(category.id);
                            } else {
                              _selected.remove(category.id);
                            }
                          }),
                        ),
                  ],
                ),
              ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => setState(() {
            _selected.clear();
            _start = null;
            _end = null;
          }),
          child: const Text('Clear'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: invalid
              ? null
              : () => Navigator.pop(
                  context,
                  TransactionFilters(
                    categoryIds: _selected,
                    start: _start,
                    end: _end,
                  ),
                ),
          child: const Text('Apply'),
        ),
      ],
    );
  }

  Widget _dateField(
    String label,
    DateTime? day,
    ValueChanged<DateTime?> select,
  ) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            icon: const Icon(Icons.calendar_today_outlined, size: 18),
            label: Text(
              day == null ? label : '$label: ${DateFormat.yMMMd().format(day)}',
            ),
            onPressed: () async {
              final picked = await pickTransactionDate(
                context,
                initialDate: day ?? _start ?? _end,
                helpText: label,
              );
              if (mounted && picked != null) setState(() => select(picked));
            },
          ),
        ),
        if (day != null)
          IconButton(
            tooltip: 'Clear $label',
            icon: const Icon(Icons.close),
            onPressed: () => setState(() => select(null)),
          ),
      ],
    );
  }
}
