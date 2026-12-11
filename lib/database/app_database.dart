import 'package:drift/drift.dart';
import 'package:decimal/decimal.dart';
import 'converters/decimal_converter.dart';

import 'daos/category_dao.dart';
import 'daos/transaction_dao.dart';
import 'utils/storage_codes.dart';
import 'tables/accounts.dart';
import 'tables/transactions.dart';
import 'tables/settings.dart';
part 'app_database.g.dart';

//annotation that tells Drift's generated code which tables and DAOS belong to this Db
@DriftDatabase(
  tables: [Accounts, Categories, Transactions, Settings],
  daos: [CategoryDao, TransactionDao],
)
//dependency injection through the constructor, the AppDatabase receives its database executor from outside and forwards it to its parent class.
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    //creates at the first time all four tables and inserts the initial Settings record.
    //transaction is used to ensure that the database is in a consistent state, and if any of the operations fail, the entire transaction will be rolled back.
    onCreate: (migrator) => transaction(() async {
      await migrator.createAll();
      await into(
        settings,
      ).insert(const SettingsCompanion(id: Value(settingsId)));
    }),

    onUpgrade: (_, from, to) async {
      throw StateError('Unsupported database schema upgrade: $from to $to.');
    },
    //enable foreign keys every database opening
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys = ON');
      final pragma = await customSelect('PRAGMA foreign_keys').getSingle();
      if (pragma.read<int>('foreign_keys') != 1) {
        throw StateError('Could not enable SQLite foreign keys.');
      }
    },
  );

  //this method executes the default category seeding inside a database transaction
  Future<void> initialize() =>
      transaction(categoryDao.seedDefaults); //atomicity all or nothing
}

//An asynchronous operation that we can wait for, but that does not return a data value when successful.
//Future is an operation that completes asynchronously, and it can either complete with a value or with an error. In this case, the Future will complete with an instance of AppDatabase when the database is successfully opened and initialized.
// <> : is a generic class to work with different data types and ensure data safety
