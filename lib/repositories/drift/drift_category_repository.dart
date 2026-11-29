import '../../database/daos/category_dao.dart';
import '../../database/category_name.dart';
import '../../database/storage_codes.dart';
import '../../domain/models/category.dart';
import '../../domain/models/transaction_type.dart';
import '../category_repository.dart';
import 'read_from_database.dart';
import 'row_mappers.dart';

final class DriftCategoryRepository implements CategoryRepository {
  DriftCategoryRepository(this._dao);

  final CategoryDao _dao;

  @override
  Future<Category?> findById(String id) async {
    const operation = 'findCategoryById';
    final row = await readFromDatabase(operation, () => _dao.findById(id));
    return row == null
        ? null
        : mapPersistedRow(operation, () => mapCategory(row));
  }

  @override
  Future<Category?> findByName(TransactionType type, String name) async {
    final key = normalizeCategoryName(name).key;
    const operation = 'findCategoryByName';
    final row = await readFromDatabase(
      operation,
      () => _dao.findByNameKey(transactionTypeCode(type), key),
    );
    return row == null
        ? null
        : mapPersistedRow(operation, () => mapCategory(row));
  }
}
