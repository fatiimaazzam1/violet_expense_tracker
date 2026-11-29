//Data Acces Object its responsibility is to communicate with the database by executing queries
import 'package:drift/drift.dart';

import '../app_database.dart';
import '../category_name.dart';
import '../default_categories.dart';
import '../storage_codes.dart';
import '../tables/categories.dart';

part 'category_dao.g.dart';

@DriftAccessor(tables: [Categories])
class CategoryDao extends DatabaseAccessor<AppDatabase>
    with _$CategoryDaoMixin {
  CategoryDao(super.attachedDatabase);

  Future<CategoryRow?> findById(String id) =>
      (select(categories)..where((row) => row.id.equals(id))).getSingleOrNull();

  Future<CategoryRow?> findByNameKey(String type, String nameKey) =>
      (select(categories)..where(
            (row) => row.type.equals(type) & row.nameKey.equals(nameKey),
          ))
          .getSingleOrNull();

  /// The caller supplies the transaction covering all seed writes.
  Future<void> seedDefaults() async {
    for (final seed in defaultCategories) {
      final normalized = normalizeCategoryName(seed.name);
      await into(categories).insert(
        CategoriesCompanion.insert(
          id: seed.id,
          name: normalized.name,
          nameKey: normalized.key,
          type: transactionTypeCode(seed.type),
          iconKey: seed.iconKey,
          isDefault: true,
          isActive: true,
        ),
        onConflict: DoNothing(target: [categories.id]),
      );
    }
  }
}
