import '../money/usd_amount.dart';
import 'transaction_type.dart';

final class Transaction {
  Transaction({
    required this.id,
    required this.amountCents,
    required this.type,
    required this.accountId,
    required this.categoryId,
    required this.date,
    this.note,
  }) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'A transaction ID is required.');
    }
    if (accountId.trim().isEmpty) {
      throw ArgumentError.value(
        accountId,
        'accountId',
        'An account is required.',
      );
    }
    if (categoryId.trim().isEmpty) {
      throw ArgumentError.value(
        categoryId,
        'categoryId',
        'A category is required.',
      );
    }
    UsdAmount.validateTransaction(amountCents);
  }

  final String id;
  final int amountCents;
  final TransactionType type;
  final String accountId;
  final String categoryId;
  final DateTime date;
  final String? note;
}
