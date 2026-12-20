//Data Acces Object its responsibility is to communicate with the database by executing queries
import 'package:drift/drift.dart';

import '../app_database.dart';
import '../utils/category_name.dart';
import '../seeds/default_categories.dart';
import '../utils/storage_codes.dart';
import '../tables/transactions.dart';

part 'category_dao.g.dart';

@DriftAccessor(tables: [Categories]) //tells drift which table this DAO accesses
class CategoryDao //executes queries throgh the already existing database instance
    extends
        DatabaseAccessor<
          AppDatabase
        > //gives DAO access to the database and query methods
    with
        _$CategoryDaoMixin //includes generated funtionality such as access to categories tables
        {
  CategoryDao(
    super.attachedDatabase,
  ); //recieves the AppDatabase instance and forwards it to the parent constructor instead of opening another connection

  // Retrieves a category by its unique ID.
  // Returns null if the category does not exist.
  // Used before operations such as renaming and deactivation.
  Future<CategoryRow?> findById(String id) =>
      (select(categories)..where((row) => row.id.equals(id))).getSingleOrNull();

  // Retrieves a category by type and normalized name.
  // Includes both active and inactive categories.
  // Used for duplicate detection, renaming and reactivation.
  // Includes inactive categories to detect duplicates
  // and reactivate existing records instead of creating new ones.
  Future<CategoryRow?> findByNameKey(String type, String nameKey) =>
      (select(categories)..where(
            (row) => row.type.equals(type) & row.nameKey.equals(nameKey),
          ))
          .getSingleOrNull();

  // Inserts predefined categories during database initialization.
  // Returns no data because its responsibility is persistence,
  // not retrieval.
  Future<void> seedDefaults() async {
    for (final seed in defaultCategories) {
      // Validates and normalizes the category name.
      final normalized = normalizeCategoryName(seed.name);

      // Await each insertion to ensure that all default
      // categories are seeded before initialization completes.
      // Propagate insertion failures to the enclosing transaction.
      await into(categories).insert(
        CategoriesCompanion.insert(
          id: seed.id,
          name: normalized.name,
          nameKey: normalized.key,
          type: transactionTypeCode(
            seed.type,
          ), // Converts the domain enum into its SQLite text value.
          iconKey: seed.iconKey,
          isDefault: true,
          isActive: true,
        ),

        // Prevents duplicate default categories when
        // database initialization runs again.
        onConflict: DoNothing(target: [categories.id]),
      );
    }
  }

  // Watches all categories and emits an updated list
  // whenever relevant category data changes in SQLite.
  Stream<List<CategoryRow>> watchCategories() => select(categories).watch();

  // Inserts a category and waits for completion.
  // The SQLite row ID is not needed because
  // categories have their own String IDs.
  Future<void> insertCategory(CategoriesCompanion category) async {
    await into(categories).insert(category);
    //no return statement cause we don't want to retiurn the integer returned by Drift containing the SQLite row ID
    // Waits for the insertion to complete before
    // returning control to the caller.
  }

  // Updates the category name and normalized name key
  // while preserving its identity and other attributes.
  // Returns the number of affected rows.
  Future<int> updateCategoryName({
    required String id,
    required String name,
    required String nameKey,
  }) => (update(categories)..where((row) => row.id.equals(id))).write(
    CategoriesCompanion(name: Value(name), nameKey: Value(nameKey)),
  );

  // Updates the category's active status for
  // deactivation or reactivation.
  // Returns the number of affected rows. 1 or 0
  Future<int> updateCategoryStatus({
    required String id,
    required bool isActive,
  }) => (update(categories)..where((row) => row.id.equals(id))).write(
    CategoriesCompanion(isActive: Value(isActive)),
  );
}
