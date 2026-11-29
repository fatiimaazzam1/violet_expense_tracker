import 'package:drift/drift.dart';

import 'accounts.dart';

part 'transactions.dart';

@DataClassName('CategoryRow')
class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  // SQLite's default BINARY collation compares the already normalized key.
  TextColumn get nameKey => text()();
  TextColumn get type => text()();
  TextColumn get iconKey => text()();
  BoolColumn get isDefault => boolean()();
  BoolColumn get isActive => boolean()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {type, nameKey},
    {id, type},
  ];

  @override
  List<String> get customConstraints => [
    'CHECK (length(trim(id)) > 0)',
    'CHECK (name = trim(name) AND instr(name, char(0)) = 0 '
        'AND length(name) BETWEEN 1 AND 30)',
    'CHECK (length(trim(name_key)) > 0 AND instr(name_key, char(0)) = 0)',
    "CHECK (type IN ('income', 'expense'))",
    'CHECK (length(trim(icon_key)) > 0)',
    'CHECK (is_default = 0 OR is_active = 1)',
  ];
}
