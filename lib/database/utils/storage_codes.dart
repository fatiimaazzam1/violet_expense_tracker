import '../../domain/models/transaction_type.dart';

export '../../domain/models/account.dart' show cashAccountId;

const settingsId = 1;

String transactionTypeCode(TransactionType type) => switch (type) {
  TransactionType.income => 'income',
  TransactionType.expense => 'expense',
};
