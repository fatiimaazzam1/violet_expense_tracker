import 'package:flutter/material.dart';

import '../../domain/models/category.dart';
import '../../domain/models/transaction.dart';
import '../../domain/models/transaction_type.dart';
import '../../domain/money/financial_effects.dart';
import '../../domain/money/usd_amount.dart';
import '../categories/category_icon.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile({
    required this.transaction,
    required this.category,
    required this.onTap,
    super.key,
  });

  final Transaction transaction;
  final Category? category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final note = transaction.note?.trim();
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: colors.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        minTileHeight: 64,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        horizontalTitleGap: 12,
        leading: CircleAvatar(
          backgroundColor: colors.primaryContainer,
          child: CategoryIcon(
            iconKey: category?.iconKey ?? 'category',
            color: colors.onPrimaryContainer,
          ),
        ),
        title: Text(
          category?.name ?? 'Category unavailable',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: note == null || note.isEmpty
            ? null
            : Text(note, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.43,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: TransactionAmount(transaction: transaction),
          ),
        ),
      ),
    );
  }
}

class TransactionAmount extends StatelessWidget {
  const TransactionAmount({required this.transaction, this.style, super.key});

  final Transaction transaction;
  final TextStyle? style;

  static Color colorFor(ThemeData theme, TransactionType type) {
    final dark = theme.brightness == Brightness.dark;
    return switch (type) {
      TransactionType.income =>
        dark ? Colors.green.shade300 : Colors.green.shade800,
      TransactionType.expense =>
        dark ? Colors.red.shade300 : Colors.red.shade800,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sign = transaction.type == TransactionType.income ? '+' : '';
    return Text(
      '$sign${UsdAmount.format(signedEffect(transaction))}',
      style: (style ?? theme.textTheme.titleSmall)?.copyWith(
        color: colorFor(theme, transaction.type),
        fontWeight: FontWeight.bold,
      ),
    );
  }
}
