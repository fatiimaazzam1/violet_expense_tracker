import 'package:drift/drift.dart';

import '../converters/decimal_converter.dart';

@DataClassName('AccountRow')
class Accounts extends Table {
  TextColumn get id =>
      text()(); //choose a TEXT storage and then finish defining the colunm(we can add a configuration like .nullable() between 2 parentheses)
  TextColumn get name => text()();
  TextColumn get type => text()();

  TextColumn get openingBalance => text().map(
    const DecimalConverter(),
  )(); //use converter to map the Decimal type to a TEXT storage in SQLITE when readimg and writing

  @override
  Set<Column> get primaryKey => {id}; //on colunm which is id is the pk

  @override
  //List cause we have multiple constraints
  List<String> get customConstraints => [
    "CHECK (id = 'cash')",
    'CHECK (length(trim(name)) > 0)',
    "CHECK (type = 'cash')",

    "CHECK (typeof(opening_balance) = 'text' AND " //ensures TEXT storage in SQLITE
        "instr(opening_balance, char(0)) = 0 AND " //ensures no embedded null characters
        "length(opening_balance) BETWEEN 4 AND 12 AND " //ensures a minimum of 4 characters (e.g., "0.00") and a maximum of 12 characters (e.g., "999999999.99")
        "substr(opening_balance, -3, 1) = '.' AND " //ensures the presence of a decimal point in the correct position
        "substr(opening_balance, 1, length(opening_balance) - 3) "
        "NOT GLOB '*[^0-9]*' AND " //ensures that all characters before the decimal point are digits
        "substr(opening_balance, -2) GLOB '[0-9][0-9]' AND " //ensures that the two characters after the decimal point are digits
        "(length(opening_balance) = 4 OR "
        "substr(opening_balance, 1, 1) <> '0'))", //ensures that if the length is greater than 4, the first character is not '0' (to prevent leading zeros)
  ];
}
