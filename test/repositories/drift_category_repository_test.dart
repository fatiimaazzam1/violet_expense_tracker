import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:violet_expense_tracker/database/app_database.dart';
import 'package:violet_expense_tracker/domain/models/add_category_result.dart';
import 'package:violet_expense_tracker/domain/models/transaction_type.dart';
import 'package:violet_expense_tracker/repositories/drift/drift_category_repository.dart';
import 'package:violet_expense_tracker/repositories/errors/repository_exception.dart';

import '../database/database_fixtures.dart';

void main() {
  late AppDatabase db;
  late DriftCategoryRepository repository;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    await db.initialize();

    repository = DriftCategoryRepository(db.categoryDao);
  });

  // Reusable helper to create a test category.
  Future<AddCategoryResult> addBooks({
    String name = 'Books',
    TransactionType type = TransactionType.expense,
    String iconKey = 'tag',
  }) {
    return repository.addCategory(name: name, type: type, iconKey: iconKey);
  }

  // TEST 1: Create a new category.
  test('creates a normalized custom category', () async {
    final result = await addBooks(name: ' Books ');

    final category = await repository.findByName(
      TransactionType.expense,
      'books',
    );

    expect(result, AddCategoryResult.created);
    expect(category, isNotNull);
    expect(category!.name, 'Books');
    expect(category.isActive, isTrue);
    expect(category.isDefault, isFalse);
    expect(category.id, isNotEmpty);
  });

  // TEST 2: Uniqueness depends on name and type.
  test('rejects duplicates within the same type', () async {
    await addBooks();

    await expectLater(addBooks(name: ' BOOKS '), throwsArgumentError);

    final result = await addBooks(type: TransactionType.income);

    expect(result, AddCategoryResult.created);
  });

  // TEST 3: Reactivate without changing identity.
  test('reactivates an inactive category with original ID', () async {
    await addBooks();

    final original = (await repository.findByName(
      TransactionType.expense,
      'Books',
    ))!;

    await repository.deactivateCategory(original.id);

    final result = await addBooks(name: 'BOOKS', iconKey: 'star');

    final restored = (await repository.findById(original.id))!;

    expect(result, AddCategoryResult.reactivated);
    expect(restored.id, original.id);
    expect(restored.name, original.name);
    expect(restored.iconKey, original.iconKey);
    expect(restored.isActive, isTrue);
  });

  // TEST 4: Rename without affecting linked transactions.
  test('rename preserves identity and transaction data', () async {
    await addBooks();

    final original = (await repository.findByName(
      TransactionType.expense,
      'Books',
    ))!;

    await insertCash(db);
    await insertMovement(db, categoryId: original.id);

    final before = await db.select(db.transactions).getSingle();

    await repository.renameCategory(id: original.id, name: 'Education');

    final renamed = (await repository.findById(original.id))!;
    final after = await db.select(db.transactions).getSingle();

    expect(renamed.name, 'Education');
    expect(renamed.id, original.id);
    expect(renamed.type, original.type);
    expect(renamed.iconKey, original.iconKey);
    expect(renamed.isActive, original.isActive);
    expect(after, before);
  });

  // TEST 5: Rename validation.
  test('protects default and inactive categories', () async {
    await expectLater(
      repository.renameCategory(id: 'food', name: 'Meals'),
      throwsArgumentError,
    );

    await addBooks();

    final category = (await repository.findByName(
      TransactionType.expense,
      'Books',
    ))!;

    // The same category can change capitalization.
    await repository.renameCategory(id: category.id, name: 'BOOKS');

    await expectLater(
      repository.renameCategory(id: category.id, name: 'Food'),
      throwsArgumentError,
    );

    await repository.deactivateCategory(category.id);

    await expectLater(
      repository.renameCategory(id: category.id, name: 'Education'),
      throwsArgumentError,
    );
  });

  // TEST 6: Soft deletion and default protection.
  test('deactivation preserves the category record', () async {
    await addBooks();

    final category = (await repository.findByName(
      TransactionType.expense,
      'Books',
    ))!;

    await repository.deactivateCategory(category.id);

    final inactive = await repository.findById(category.id);

    expect(inactive, isNotNull);
    expect(inactive!.isActive, isFalse);

    // Repeating deactivation does not change the final state.
    await repository.deactivateCategory(category.id);

    await expectLater(
      repository.deactivateCategory('food'),
      throwsArgumentError,
    );

    await expectLater(
      repository.deactivateCategory('missing'),
      throwsArgumentError,
    );
  });

  // TEST 7: Reject invalid input.
  test('rejects invalid category names', () async {
    await expectLater(addBooks(name: '   '), throwsArgumentError);

    await expectLater(
      addBooks(name: List.filled(31, 'a').join()),
      throwsArgumentError,
    );
  });

  // TEST 8: Reactive repository data.
  test('watchCategories emits updated domain models', () async {
    final iterator = StreamIterator(repository.watchCategories());

    try {
      expect(await iterator.moveNext(), isTrue);
      expect(iterator.current, hasLength(9));

      final next = iterator.moveNext();

      await addBooks();

      expect(await next, isTrue);
      expect(iterator.current, hasLength(10));

      expect(iterator.current.any((c) => c.name == 'Books'), isTrue);
    } finally {
      await iterator.cancel();
    }
  });

  // TEST 9: Database stream error handling.
  test('classifies database stream failures as storage errors', () async {
    // Simulate database failure in the temporary database only.
    await db.customStatement('DROP TABLE categories');

    await expectLater(
      repository.watchCategories().first,
      throwsA(
        isA<RepositoryException>().having(
          (error) => error.kind,
          'kind',
          RepositoryFailureKind.storage,
        ),
      ),
    );
  });

  // TEST 10: Mapping error handling.
  test('classifies invalid persisted data', () async {
    // Simulate damaged data in the temporary database only.
    await db.customStatement('PRAGMA ignore_check_constraints = ON');

    try {
      await db.customStatement(
        "UPDATE categories SET type = 'unknown' WHERE id = 'food'",
      );
    } finally {
      await db.customStatement('PRAGMA ignore_check_constraints = OFF');
    }

    await expectLater(
      repository.watchCategories().first,
      throwsA(
        isA<RepositoryException>().having(
          (error) => error.kind,
          'kind',
          RepositoryFailureKind.invalidData,
        ),
      ),
    );
  });
}
