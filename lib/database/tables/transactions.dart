part of 'categories.dart';

@DataClassName('TransactionRow')
class Transactions extends Table {
  TextColumn get id => text()();
  TextColumn get accountId => text().references(
    Accounts,
    #id,
    onDelete: KeyAction.restrict,
    onUpdate: KeyAction.restrict,
  )();
  TextColumn get categoryId => text()();
  TextColumn get type => text()();
  IntColumn get amountCents => integer()();
  TextColumn get localDate => text()();
  TextColumn get note => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'CHECK (length(trim(id)) > 0)',
    "CHECK (type IN ('income', 'expense'))",
    "CHECK (typeof(amount_cents) = 'integer' AND "
        'amount_cents BETWEEN 1 AND 99999999999)',
    "CHECK (local_date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]' "
        "AND date(local_date, '+0 days') IS local_date)",
    'CHECK (note IS NULL OR (instr(note, char(0)) = 0 AND length(note) <= 200))',
    'FOREIGN KEY (category_id, type) REFERENCES categories (id, type) '
        'ON DELETE RESTRICT ON UPDATE RESTRICT',
  ];
}
