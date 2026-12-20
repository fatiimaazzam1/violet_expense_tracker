import '../../database/daos/category_dao.dart';
import '../../database/utils/category_name.dart';
import '../../database/utils/storage_codes.dart';
import '../../domain/models/category.dart';
import '../../domain/models/transaction_type.dart';
import '../../domain/models/add_category_result.dart';
import '../contracts/category_repository.dart';
import 'read_from_database.dart';
import 'row_mappers.dart';
import 'package:uuid/uuid.dart';
import '../../database/app_database.dart'; //we need driftgenerated CategoriesCompanions

final class DriftCategoryRepository implements CategoryRepository {
  DriftCategoryRepository(
    this._dao,
  ); //the repo receives an existing DAO instance
  //dependency injection

  final CategoryDao _dao;

  //FIND CATEGPRY BY ID
  @override
  Future<Category?> findById(String id) async {
    const operation = 'findCategoryById';
    final row = await readFromDatabase(operation, () => _dao.findById(id));
    return row == null
        ? null
        : mapPersistedRow(operation, () => mapCategory(row));
  }

  //FIND CATEGORY BY NAME
  @override
  Future<Category?> findByName(TransactionType type, String name) async {
    final key = normalizeCategoryName(
      name,
    ).key; //executes before db cause we prepare the search va;ue before with normalized key "food"
    const operation = 'findCategoryByName';
    final row = await readFromDatabase(
      operation,
      () => _dao.findByNameKey(transactionTypeCode(type), key),
    );
    return row == null
        ? null
        : mapPersistedRow(operation, () => mapCategory(row));
  }

  //WATCH CATEGORIES
  @override
  Stream<List<Category>> watchCategories() {
    const operation = 'watchCategories';

    return watchFromDatabase(operation, () => _dao.watchCategories()).map(
      (rows) =>
          mapPersistedRow(operation, () => rows.map(mapCategory).toList()),
    );
  }

  //ADD CATEGORY
  @override
  Future<AddCategoryResult> addCategory({
    required String name,
    required TransactionType type,
    required String iconKey,
  }) async {
    final normalized = normalizeCategoryName(name);
    final typeCode = transactionTypeCode(type);
    return runDatabaseOperation(
      'addCategory',
      //attachedDatabase gives us access to appdatabase
      () => _dao.attachedDatabase.transaction(() async {
        final existing = await _dao.findByNameKey(typeCode, normalized.key);
        //CASE1 : CATEGORY EXIST
        if (existing != null) {
          //Possibility 1: Active Category
          if (existing.isActive) {
            throw ArgumentError('Category already exists.');
          }
          //Possibility 2: Inactive Category
          final affectedRows = await _dao.updateCategoryStatus(
            id: existing.id,
            isActive: true,
          );
          if (affectedRows != 1) {
            // Stop execution immediately if the update fails.
            throw StateError('Category reactivation failed.'); //guard clause
          }

          return AddCategoryResult.reactivated;
        }

        //CASE2: NEW CATEGORY
        final id = const Uuid()
            .v4(); //generate random unique id v4 based on random values
        // Insert a new custom category.
        await _dao.insertCategory(
          CategoriesCompanion.insert(
            id: id,
            name: normalized.name,
            nameKey: normalized.key,
            type: typeCode,
            iconKey: iconKey,
            isDefault: false,
            isActive: true,
          ),
        );

        return AddCategoryResult.created;
      }),
    );
  }

  //RENAME CATEGORY
  @override
  Future<void> renameCategory({
    required String id,
    required String name,
  }) async {
    final normalized = normalizeCategoryName(name);

    return runDatabaseOperation(
      'renameCategory',
      () => _dao.attachedDatabase.transaction(() async {
        // Find the category to rename.
        final existing = await _dao.findById(id); //wait for the database result

        // Validate the category.
        if (existing == null) {
          throw ArgumentError('Category does not exist.');
        }

        if (existing.isDefault) {
          throw ArgumentError('Default categories cannot be renamed.');
        }

        if (!existing.isActive) {
          throw ArgumentError('Inactive categories cannot be renamed.');
        }

        // Check whether another category has the same name.
        final duplicate = await _dao.findByNameKey(
          existing.type,
          normalized.key,
        );

        if (duplicate != null && duplicate.id != id) {
          throw ArgumentError('Category already exists.');
        }

        // Update only the name and normalized key.
        final affectedRows = await _dao.updateCategoryName(
          id: id,
          name: normalized.name,
          nameKey: normalized.key,
        );

        // Ensure exactly one record was updated.
        if (affectedRows != 1) {
          throw StateError('Category rename failed.');
        }
      }),
    );
  }

  //DEACTVATE CATEGORY
  @override
  Future<void> deactivateCategory(String id) async {
    return runDatabaseOperation(
      'deactivateCategory',
      () => _dao.attachedDatabase.transaction(() async {
        // Find the category using its ID.
        final existing = await _dao.findById(id);

        // Reject the operation if the category does not exist.
        if (existing == null) {
          throw ArgumentError('Category does not exist.');
        }

        // Default categories cannot be deactivated.
        if (existing.isDefault) {
          throw ArgumentError('Default categories cannot be deactivated.');
        }

        // No need to update an already inactive category.
        if (!existing.isActive) {
          return;
        }

        // Soft delete: change the status without deleting the record.
        final affectedRows = await _dao.updateCategoryStatus(
          id: id,
          isActive: false,
        );

        // Make sure exactly one category was updated.
        if (affectedRows != 1) {
          throw StateError('Category deactivation failed.');
        }
      }),
    );
  }
}
