import 'package:drift/drift.dart' show QueryExecutor;
import 'package:get/get.dart';

import '../database/app_database.dart';
import '../database/connection.dart';
import '../repositories/contracts/account_repository.dart';
import '../repositories/contracts/category_repository.dart';
import '../repositories/drift/drift_account_repository.dart';
import '../repositories/drift/drift_category_repository.dart';
import '../repositories/drift/drift_settings_repository.dart';
import '../repositories/drift/drift_transaction_repository.dart';
import '../repositories/contracts/settings_repository.dart';
import '../repositories/contracts/transaction_repository.dart';

class DriftRepositoryBinding extends Bindings {
  DriftRepositoryBinding._(this.database)
    : accountRepository = DriftAccountRepository(database);

  final AppDatabase database;
  final AccountRepository accountRepository;

  /// The app-wide caller owns the returned database and its shutdown.
  static Future<DriftRepositoryBinding> initialize({
    QueryExecutor? executor,
  }) async {
    final database = AppDatabase(executor ?? openAppDatabaseConnection());
    try {
      await database.initialize();
      return DriftRepositoryBinding._(database);
    } catch (error, stackTrace) {
      try {
        await database.close(); // Closes the database if initialization fails
        // and propagates the original exception.
      } finally {
        Error.throwWithStackTrace(error, stackTrace);
      }
    }
  }

  @override
  void dependencies() {
    if (Get.isRegistered<AppDatabase>() ||
        Get.isRegistered<AccountRepository>() ||
        Get.isRegistered<CategoryRepository>() ||
        Get.isRegistered<TransactionRepository>() ||
        Get.isRegistered<SettingsRepository>()) {
      throw StateError('Drift dependencies are already registered.');
    }

    Get.put<AppDatabase>(database, permanent: true);
    Get.put<AccountRepository>(accountRepository, permanent: true);
    Get.put<CategoryRepository>(
      DriftCategoryRepository(database.categoryDao),
      permanent: true,
    );
    Get.put<TransactionRepository>(
      DriftTransactionRepository(database.transactionDao),
      permanent: true,
    );
    Get.put<SettingsRepository>(
      DriftSettingsRepository(database),
      permanent: true,
    );
  }
}
