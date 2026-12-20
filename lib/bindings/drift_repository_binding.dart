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
  // Created in the constructor's initializer list.
  final AccountRepository accountRepository;

  /// Creates and initializes the database and prepares the binding instance.
  /// The app-wide caller owns the returned database and its shutdown.
  static Future<DriftRepositoryBinding> initialize({
    QueryExecutor? executor, // Runs database operations for Drift.
  }) async {
    // Creates one AppDatabase instance.
    // With `??`, use the supplied executor if it is non-null.
    final database = AppDatabase(
      executor ?? openAppDatabaseConnection(), // Use the default if null.
    );
    try {
      // Wait for asynchronous setup,
      // such as seeding the default categories in SQLite.
      await database.initialize();
      // Creates the binding instance and its account repository.
      return DriftRepositoryBinding._(
        database, // Use the database initialized above.
      );
    } catch (error, stackTrace) {
      try {
        // Try to close the database if initialization fails,
        // then let the finally block propagate the original exception.
        await database.close();
      } finally {
        // Rethrow the original initialization error,
        // even if closing the database fails.
        Error.throwWithStackTrace(
          error,
          stackTrace, // Keep the original stack trace.
        );
      }
    }
  }

  // Registers the initialized database and repositories with GetX.
  @override
  void dependencies() {
    // Prevent duplicate dependency registration.
    // If any Drift dependency is already registered,
    // stop execution before registering dependencies again.
    if (Get.isRegistered<AppDatabase>() ||
        Get.isRegistered<AccountRepository>() ||
        Get.isRegistered<CategoryRepository>() ||
        Get.isRegistered<TransactionRepository>() ||
        Get.isRegistered<SettingsRepository>()) {
      throw StateError('Drift dependencies are already registered.');
    }

    // Get.put registers the existing AppDatabase instance immediately.
    // Other parts of the app can retrieve the same instance with
    // Get.find<AppDatabase>() without receiving it through a constructor.
    Get.put<AppDatabase>(
      database,
      permanent: true, // Keep this shared instance registered.
    );

    // Register the existing AccountRepository instance created
    // during startup to reuse it throughout the application.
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
      // Keeps GetX from automatically removing this dependency when unused.
      permanent: true,
    );
  }
}
