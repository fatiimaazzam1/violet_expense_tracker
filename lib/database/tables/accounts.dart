import 'package:drift/drift.dart';

@DataClassName('AccountRow')
class Accounts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get type => text()();
  IntColumn get openingBalanceCents => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK (id = 'cash')",
    'CHECK (length(trim(name)) > 0)',
    "CHECK (type = 'cash')",
    // SQLite constraints are static SQL. The schema tests use UsdAmount's cap.
    "CHECK (typeof(opening_balance_cents) = 'integer' AND "
        'opening_balance_cents BETWEEN 0 AND 99999999999)',
  ];
}
