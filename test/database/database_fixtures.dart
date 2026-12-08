import 'package:decimal/decimal.dart';
import 'package:violet_expense_tracker/database/app_database.dart';
import 'package:violet_expense_tracker/database/utils/category_name.dart';
import 'package:violet_expense_tracker/database/utils/storage_codes.dart';
import 'package:violet_expense_tracker/domain/models/transaction_type.dart';

Future<void> insertCash(AppDatabase db, {Decimal? openingBalance}) async {
  await db
      .into(db.accounts)
      .insert(
        AccountsCompanion.insert(
          id: cashAccountId,
          name: 'Cash',
          type: 'cash',
          openingBalance: openingBalance ?? Decimal.zero,
        ),
      );
}

Future<void> insertCategory(
  AppDatabase db, {
  required String id,
  required String name,
  TransactionType type = TransactionType.expense,
  bool active = true,
}) async {
  final normalized = normalizeCategoryName(name);
  await db
      .into(db.categories)
      .insert(
        CategoriesCompanion.insert(
          id: id,
          name: normalized.name,
          nameKey: normalized.key,
          type: transactionTypeCode(type),
          iconKey: 'tag',
          isDefault: false,
          isActive: active,
        ),
      );
}

Future<void> insertMovement(
  AppDatabase db, {
  String id = 'movement',
  String accountId = cashAccountId,
  String categoryId = 'food',
  String type = 'expense',
  Object amount = '1.25',
  String date = '2024-02-29',
  String? note,
}) => db.customStatement(
  'INSERT INTO transactions '
  '(id, account_id, category_id, type, amount, local_date, note) '
  'VALUES (?, ?, ?, ?, ?, ?, ?)',
  [id, accountId, categoryId, type, amount, date, note],
);
