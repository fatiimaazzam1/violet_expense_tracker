import '../../database/app_database.dart';
import '../../domain/models/account.dart';
import '../../domain/models/app_settings.dart';
import '../../domain/models/category.dart';
import '../../domain/models/transaction.dart';
import '../../domain/models/transaction_type.dart';
import '../errors/repository_exception.dart';

//Decodes values already read from SQLite, including domain validation.
//<T> generic return type, allowing reuse for different models
//Operation: name of te repo operation
//decode: execute the mapping function
//catch error and where occured

T mapPersistedRow<T>(String operation, T Function() decode) {
  try {
    return decode();
  } catch (error, stackTrace) {
    // RangeError is a subtype of ArgumentError.
    if (error is! ArgumentError && error is! FormatException) rethrow;
    Error.throwWithStackTrace(
      RepositoryException(
        operation: operation,
        kind: RepositoryFailureKind.invalidData,
        cause: error,
      ),
      stackTrace,
    );
  }
}

Account mapAccount(AccountRow row) => Account(
  id: row.id,
  name: row.name,
  type: switch (row.type) {
    'cash' => AccountType.cash,
    _ => throw FormatException('Unknown account type', row.type),
  },
  openingBalance: row.openingBalance,
);

Category mapCategory(CategoryRow row) => Category(
  id: row.id,
  name: row.name,
  type: _readTransactionType(row.type),
  iconKey: row.iconKey,
  isDefault: row.isDefault,
  isActive: row.isActive,
);

Transaction mapTransaction(TransactionRow row) => Transaction(
  id: row.id,
  accountId: row.accountId,
  categoryId: row.categoryId,
  type: _readTransactionType(row.type),
  amount: row.amount,
  date: DateTime.parse(row.localDate),
  note: row.note,
);

AppSettings mapSettings(SettingsRow row) => AppSettings(
  theme: switch (row.theme) {
    'light' => ThemePreference.light,
    'dark' => ThemePreference.dark,
    _ => throw FormatException('Unknown theme preference', row.theme),
  },
  reportingCurrency: switch (row.reportingCurrency) {
    'usd' => ReportingCurrency.usd,
    'lbp' => ReportingCurrency.lbp,
    _ => throw FormatException(
      'Unknown reporting currency',
      row.reportingCurrency,
    ),
  },
  lbpPerUsd: row.lbpPerUsd,
  onboardingCompleted: row.onboardingCompleted,
);

TransactionType _readTransactionType(String code) => switch (code) {
  'income' => TransactionType.income,
  'expense' => TransactionType.expense,
  _ => throw FormatException('Unknown transaction type', code),
};
