import 'package:drift/drift.dart';

import 'daos/category_dao.dart';
import 'daos/transaction_dao.dart';
import 'storage_codes.dart';
import 'tables/accounts.dart';
import 'tables/categories.dart';
import 'tables/settings.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [Accounts, Categories, Transactions, Settings],
  daos: [CategoryDao, TransactionDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) => transaction(migrator.createAll),
    onUpgrade: (_, from, to) async {
      throw StateError('Unsupported database schema upgrade: $from to $to.');
    },
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys = ON');
      final pragma = await customSelect('PRAGMA foreign_keys').getSingle();
      if (pragma.read<int>('foreign_keys') != 1) {
        throw StateError('Could not enable SQLite foreign keys.');
      }
    },
  );

  /// Opens the database and ensures all initial records in one transaction.
  Future<void> initialize() => transaction(() async {
    await categoryDao.seedDefaults();
    await into(settings).insert(
      const SettingsCompanion(id: Value(settingsId)),
      onConflict: DoNothing(target: [settings.id]),
    );
  });
}
