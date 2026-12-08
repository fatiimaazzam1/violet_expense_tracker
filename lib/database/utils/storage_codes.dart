import '../../domain/models/transaction_type.dart';

const cashAccountId = 'cash';
const settingsId = 1;

String transactionTypeCode(TransactionType type) => switch (type) {
  TransactionType.income => 'income',
  TransactionType.expense => 'expense',
};
