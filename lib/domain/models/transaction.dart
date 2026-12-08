import 'package:decimal/decimal.dart';
import '../money/usd_amount.dart';
import 'transaction_type.dart';

final class Transaction {
  Transaction({
    required this.id,
    required this.amount,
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
    UsdAmount.validateTransaction(
      amount,
    ); //if UI validation is bypassed, this will validate the amount of the transaction (testing on postman for example)
  }

  final String id;
  final Decimal amount;
  final TransactionType type;
  final String accountId;
  final String categoryId;
  final DateTime date;
  final String? note;
}
