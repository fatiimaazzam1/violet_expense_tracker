import 'package:drift/drift.dart';
import '../converters/decimal_converter.dart';
import 'accounts.dart';

part 'categories.dart';

// Transactions table

@DataClassName('TransactionRow')
class Transactions extends Table {
  TextColumn get id => text()();
  TextColumn get accountId => text().references(
    Accounts,
    #id,
    onDelete: KeyAction
        .restrict, //cannot delete the account while transactions reference it
    onUpdate: KeyAction
        .restrict, // cannot cahnge account's id while transactions reference it
  )();
  TextColumn get categoryId => text()();
  TextColumn get type => text()();
  TextColumn get amount => text().map(const DecimalConverter())();
  TextColumn get localDate => text()(); //calender date
  TextColumn get note => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    // Transaction ID must not be empty.
    'CHECK (length(trim(id)) > 0)',

    // Only income and expense transaction types are allowed.
    "CHECK (type IN ('income', 'expense'))",

    // Validate the amount stored as TEXT.
    "CHECK ("
        // Ensure TEXT storage.
        "typeof(amount) = 'text' AND "
        // Prevent hidden null characters.
        "instr(amount, char(0)) = 0 AND "
        // Amount must be between 4 and 12 characters.
        // Maximum allowed amount: 999999999.99.
        "length(amount) BETWEEN 4 AND 12 AND "
        // After removing digits from both ends,
        // only one decimal point must remain.
        "trim(amount, '0123456789') = '.' AND "
        // Ensure exactly two digits after the decimal point.
        "substr(amount, -3, 1) = '.' AND "
        // Prevent unnecessary leading zeros, e.g. 025.50.
        "(length(amount) = 4 OR substr(amount, 1, 1) != '0') AND "
        // Transaction amount must be greater than zero.
        "amount != '0.00'"
        ")",

    // Validate the transaction date.
    // Ensure YYYY-MM-DD format and a valid calendar date.
    "CHECK (length(local_date) = 10 AND "
        "date(local_date, '+0 days') IS local_date)",

    // Note is optional.
    // If provided, it cannot exceed 200 characters
    // or contain hidden null characters.
    'CHECK (note IS NULL OR '
        '(length(note) <= 200 AND instr(note, char(0)) = 0))',

    // Composite foreign key:
    // Ensure the category exists and matches the transaction type.
    'FOREIGN KEY (category_id, type) '
        'REFERENCES categories (id, type) '
        // Prevent deleting a category referenced by transactions.
        'ON DELETE RESTRICT '
        // Prevent changing a referenced category ID or type.
        'ON UPDATE RESTRICT',
  ];
}
//references:creates relationship
//restrict:protect the relationship

//{category_id, type}FK:Ensures the transaction references a category with the correct type.
