import 'package:drift/drift.dart';

@DataClassName('SettingsRow')
class Settings extends Table {
  IntColumn get id => integer()();
  TextColumn get theme => text().withDefault(const Constant('light'))();
  TextColumn get reportingCurrency =>
      text().withDefault(const Constant('usd'))();
  IntColumn get lbpPerUsdHundredths => integer().nullable()();
  BoolColumn get onboardingCompleted =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'CHECK (id = 1)',
    "CHECK (theme IN ('light', 'dark'))",
    "CHECK (reporting_currency IN ('usd', 'lbp'))",
    "CHECK (lbp_per_usd_hundredths IS NULL OR ("
        "typeof(lbp_per_usd_hundredths) = 'integer' AND lbp_per_usd_hundredths > 0))",
    "CHECK (reporting_currency <> 'lbp' OR lbp_per_usd_hundredths IS NOT NULL)",
  ];
}
