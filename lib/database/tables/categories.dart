part of 'transactions.dart';

@DataClassName('CategoryRow')
class Categories extends Table {
  TextColumn get id => text()(); //cat-123
  TextColumn get name => text()(); //Food
  TextColumn get nameKey =>
      text()(); //food (used to detects duplicates custom category names)
  TextColumn get type => text()();
  TextColumn get iconKey => text()();
  BoolColumn get isDefault => boolean()();
  BoolColumn get isActive => boolean()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {
      type,
      nameKey,
    }, //prevents duplicate custom category names for the same type (income or expense)
    {
      id,
      type,
    }, //allows the Transactions table to reference the categoryID and type together using a composite foreign key
  ];

  @override
  List<String> get customConstraints => [
    'CHECK (length(trim(id)) > 0)', //id cannot be empty
    'CHECK (name = trim(name) AND instr(name, char(0)) = 0 ' //no surounding spaces and null characters
        'AND length(name) BETWEEN 1 AND 30)', //name betwen 1-30 characters
    'CHECK (length(trim(name_key)) > 0 AND instr(name_key, char(0)) = 0)', //name_key cannot be empty and cannot contain null characters
    "CHECK (type IN ('income', 'expense'))", //only these two types
    'CHECK (length(trim(icon_key)) > 0)', //icon_key cannot be empty
    'CHECK (is_default = 0 OR is_active = 1)',
  ];
}
