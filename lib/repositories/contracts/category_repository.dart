import '../../domain/models/add_category_result.dart';

import '../../domain/models/category.dart';
import '../../domain/models/transaction_type.dart';

abstract interface class CategoryRepository {
  Future<Category?> findById(String id);

  Future<Category?> findByName(TransactionType type, String name);

  Stream<List<Category>> watchCategories();

  Future<AddCategoryResult> addCategory({
    required String name,
    required TransactionType type,
    required String iconKey,
  });

  Future<void> renameCategory({
    required String id,
    required String name,
  }); //we dont need namekey cause the repo
  //generates it through normalizeCategoryName()
  //Future void because the repos handles the affected row count internally and throws exception if operation fails

  Future<void> deactivateCategory(String id);
}
