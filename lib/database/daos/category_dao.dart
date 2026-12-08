//Data Acces Object its responsibility is to communicate with the database by executing queries
import 'package:drift/drift.dart';

import '../app_database.dart';
import '../utils/category_name.dart';
import '../seeds/default_categories.dart';
import '../utils/storage_codes.dart';
import '../tables/transactions.dart';

part 'category_dao.g.dart';

@DriftAccessor(tables: [Categories])
class CategoryDao extends DatabaseAccessor<AppDatabase>
    with _$CategoryDaoMixin {
  CategoryDao(super.attachedDatabase);
  // Retrieves a category by its unique ID.
  Future<CategoryRow?> findById(String id) =>
      (select(categories)..where((row) => row.id.equals(id))).getSingleOrNull();
  // Finds a category by type and normalized name,
  // including inactive categories.
  Future<CategoryRow?> findByNameKey(String type, String nameKey) =>
      (select(categories)..where(
            (row) => row.type.equals(type) & row.nameKey.equals(nameKey),
          ))
          .getSingleOrNull();

  Future<void> seedDefaults() async {
    for (final seed in defaultCategories) {
      final normalized = normalizeCategoryName(seed.name);
      await into(categories).insert(
        CategoriesCompanion.insert(
          id: seed.id,
          name: normalized.name,
          nameKey: normalized.key,
          type: transactionTypeCode(
            seed.type,
          ), //domain enum converted into a storage String
          iconKey: seed.iconKey,
          isDefault: true,
          isActive: true,
        ),
        onConflict: DoNothing(
          target: [categories.id], //itempotent
        ), //dont insert same default category repeadetly if AppDatabase.initialize execute the seeding opertion every thime app starts
      );
    }
  }
}
