import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:violet_expense_tracker/database/app_database.dart';

void main() {
  late AppDatabase db; //initialize db later

  //executes before each step
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.initialize();
  });

  //executes after each test
  tearDown(() async {
    await db.close();
  });

  // Reusable helper for inserting a custom category.
  Future<void> insertBooks() {
    return db.categoryDao.insertCategory(
      CategoriesCompanion.insert(
        id: 'cat-123',
        name: 'Books',
        nameKey: 'books',
        type: 'expense',
        iconKey: 'tag',
        isDefault: false,
        isActive: true,
      ),
    );
  }

  // TEST 1: Initial stream emission.
  test('watchCategories emits nine default categories', () async {
    final categories = await db.categoryDao.watchCategories().first;

    expect(categories, hasLength(9));
    expect(categories.every((c) => c.isDefault), isTrue);
    expect(categories.every((c) => c.isActive), isTrue);
  });

  // TEST 2: Insert a custom category.
  test('insertCategory persists a new category', () async {
    await insertBooks();

    final category = await db.categoryDao.findById('cat-123');

    expect(category, isNotNull);
    expect(category!.name, 'Books');
    expect(category.nameKey, 'books');
    expect(category.type, 'expense');
    expect(category.iconKey, 'tag');
    expect(category.isDefault, isFalse);
    expect(category.isActive, isTrue);
  });

  // TEST 3: Stream emits updated data after insertion.
  test('watchCategories emits changes after insertion', () async {
    final iterator = StreamIterator(db.categoryDao.watchCategories());

    try {
      expect(await iterator.moveNext(), isTrue);
      expect(iterator.current, hasLength(9));

      final nextEmission = iterator.moveNext();

      await insertBooks();

      expect(await nextEmission, isTrue);
      expect(iterator.current, hasLength(10));

      expect(iterator.current.any((c) => c.id == 'cat-123'), isTrue);
    } finally {
      await iterator.cancel();
    }
  });

  // TEST 4: Rename while preserving other attributes.
  test('updateCategoryName preserves category identity', () async {
    await insertBooks();

    final affectedRows = await db.categoryDao.updateCategoryName(
      id: 'cat-123',
      name: 'Education',
      nameKey: 'education',
    );

    final category = await db.categoryDao.findById('cat-123');

    expect(affectedRows, 1);
    expect(category, isNotNull);
    expect(category!.id, 'cat-123');
    expect(category.name, 'Education');
    expect(category.nameKey, 'education');
    expect(category.type, 'expense');
    expect(category.iconKey, 'tag');
    expect(category.isDefault, isFalse);
    expect(category.isActive, isTrue);

    expect(await db.categoryDao.findByNameKey('expense', 'books'), isNull);
  });

  // TEST 5: Deactivate and reactivate without deleting.
  test('updateCategoryStatus preserves the original record', () async {
    await insertBooks();

    final deactivated = await db.categoryDao.updateCategoryStatus(
      id: 'cat-123',
      isActive: false,
    );

    final inactive = await db.categoryDao.findById('cat-123');

    expect(deactivated, 1);
    expect(inactive, isNotNull);
    expect(inactive!.isActive, isFalse);

    // Inactive categories remain searchable.
    final found = await db.categoryDao.findByNameKey('expense', 'books');

    expect(found?.id, 'cat-123');

    final reactivated = await db.categoryDao.updateCategoryStatus(
      id: 'cat-123',
      isActive: true,
    );

    final active = await db.categoryDao.findById('cat-123');

    expect(reactivated, 1);
    expect(active, isNotNull);
    expect(active!.isActive, isTrue);
    expect(active.id, 'cat-123');
    expect(active.name, 'Books');
    expect(active.iconKey, 'tag');
    expect(active.type, 'expense');

    final categories = await db.categoryDao.watchCategories().first;

    expect(categories, hasLength(10));
  });

  // TEST 6: Updating a nonexistent category.
  test('updates return zero for a nonexistent category', () async {
    final renamed = await db.categoryDao.updateCategoryName(
      id: 'missing',
      name: 'Education',
      nameKey: 'education',
    );

    final updated = await db.categoryDao.updateCategoryStatus(
      id: 'missing',
      isActive: false,
    );

    expect(renamed, 0);
    expect(updated, 0);
  });
}
