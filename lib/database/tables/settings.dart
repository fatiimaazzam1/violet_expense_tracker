import 'package:drift/drift.dart';

import '../converters/decimal_converter.dart';

@DataClassName('SettingsRow')
class Settings extends Table {
  IntColumn get id => integer()();

  TextColumn get theme => text().withDefault(const Constant('light'))();

  TextColumn get reportingCurrency =>
      text().withDefault(const Constant('usd'))();

  TextColumn get lbpPerUsd => text().map(const DecimalConverter()).nullable()();

  BoolColumn get onboardingCompleted =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    // Only one settings record is allowed.
    'CHECK (id = 1)',

    // Only light and dark themes are allowed.
    "CHECK (theme IN ('light', 'dark'))",

    // Only USD and LBP reporting currencies are allowed.
    "CHECK (reporting_currency IN ('usd', 'lbp'))",

    // Exchange rate can be null.
    // If provided, it must be positive with two decimal places.
    "CHECK (lbp_per_usd IS NULL OR ("
        "typeof(lbp_per_usd) = 'text' AND "
        "instr(lbp_per_usd, char(0)) = 0 AND "
        "length(lbp_per_usd) >= 4 AND "
        "trim(lbp_per_usd, '0123456789') = '.' AND "
        "substr(lbp_per_usd, -3, 1) = '.' AND "
        "(length(lbp_per_usd) = 4 OR "
        "substr(lbp_per_usd, 1, 1) != '0') AND "
        "lbp_per_usd != '0.00'))",

    // LBP cannot be selected without an exchange rate.
    "CHECK (reporting_currency != 'lbp' "
        "OR lbp_per_usd IS NOT NULL)",
  ];
}
