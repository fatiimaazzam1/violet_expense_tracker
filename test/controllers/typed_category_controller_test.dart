import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:violet_expense_tracker/controllers/typed_category_controller.dart';
import 'package:violet_expense_tracker/domain/models/category.dart';
import 'package:violet_expense_tracker/domain/models/add_category_result.dart';
import 'package:violet_expense_tracker/domain/models/transaction_type.dart';
import 'package:violet_expense_tracker/repositories/contracts/category_repository.dart';
import 'package:violet_expense_tracker/repositories/errors/repository_exception.dart';

// Fake repository used only for testing.
class FakeCategoryRepository implements CategoryRepository {
  final streams = <StreamController<List<Category>>>[];

  Object? writeFailure;
  Completer<AddCategoryResult>? pendingAdd;
  Completer<void>? cancellationGate;

  AddCategoryResult addResult = AddCategoryResult.created;

  int addCalls = 0;

  StreamController<List<Category>> get currentStream => streams.last;

  @override
  Stream<List<Category>> watchCategories() {
    final stream = StreamController<List<Category>>(
      onCancel: () async {
        await cancellationGate?.future;
      },
    );

    streams.add(stream);
    return stream.stream;
  }

  @override
  Future<Category?> findById(String id) async => null;

  @override
  Future<Category?> findByName(TransactionType type, String name) async => null;

  void checkFailure() {
    final failure = writeFailure;

    if (failure != null) {
      throw failure;
    }
  }

  @override
  Future<AddCategoryResult> addCategory({
    required String name,
    required TransactionType type,
    required String iconKey,
  }) async {
    addCalls++;
    checkFailure();

    if (pendingAdd != null) {
      return pendingAdd!.future;
    }

    return addResult;
  }

  @override
  Future<void> renameCategory({
    required String id,
    required String name,
  }) async {
    checkFailure();
  }

  @override
  Future<void> deactivateCategory(String id) async {
    checkFailure();
  }
}

void main() {
  late FakeCategoryRepository repository;
  late TypedCategoryController controller;

  final salary = Category(
    id: 'salary',
    name: 'Salary',
    type: TransactionType.income,
    iconKey: 'tag',
    isDefault: true,
    isActive: true,
  );

  final books = Category(
    id: 'books',
    name: 'Books',
    type: TransactionType.expense,
    iconKey: 'tag',
    isDefault: false,
    isActive: true,
  );

  final inactiveBooks = Category(
    id: 'books',
    name: 'Books',
    type: TransactionType.expense,
    iconKey: 'tag',
    isDefault: false,
    isActive: false,
  );

  // Allow pending asynchronous stream events to be delivered.
  Future<void> flushEvents() => Future<void>.delayed(Duration.zero);

  setUp(() {
    Get.testMode = true;

    repository = FakeCategoryRepository();

    // Registering the controller triggers its GetX lifecycle.
    controller = Get.put(TypedCategoryController(repository));
  });

  tearDown(() async {
    // Remove the controller and trigger onClose().
    if (Get.isRegistered<TypedCategoryController>()) {
      await Get.delete<TypedCategoryController>(force: true);
    }

    // Release the fake repository's resources.
    for (final stream in repository.streams) {
      await stream.close();
    }

    Get.testMode = false;
  });

  // TEST 1: Initialization and first stream emission.
  test('loads categories when controller initializes', () async {
    expect(controller.isLoading.value, isTrue);
    expect(repository.streams, hasLength(1));

    repository.currentStream.add([salary, books]);

    await flushEvents();

    expect(controller.categories, hasLength(2));
    expect(controller.isLoading.value, isFalse);
    expect(controller.error.value, isNull);
  });

  // TEST 2: Filter active income and expense categories.
  test('filters categories by type and active status', () async {
    repository.currentStream.add([salary, inactiveBooks]);

    await flushEvents();

    expect(controller.categories, hasLength(2));
    expect(controller.incomeCategories, [salary]);
    expect(controller.expenseCategories, isEmpty);
  });

  // TEST 3: Receive updated data without creating another subscription.
  test('updates reactive categories from the same stream', () async {
    repository.currentStream.add([salary, books]);
    await flushEvents();

    expect(controller.expenseCategories, [books]);

    repository.currentStream.add([salary, inactiveBooks]);
    await flushEvents();

    expect(controller.expenseCategories, isEmpty);
    expect(controller.categories, hasLength(2));
    expect(repository.streams, hasLength(1));
  });

  // TEST 4: Stream failure and retry.
  test('handles stream error and successfully retries', () async {
    repository.currentStream.addError(StateError('Simulated stream failure'));

    await flushEvents();

    expect(controller.error.value, isNotNull);
    expect(controller.isLoading.value, isFalse);

    await controller.retry();

    expect(repository.streams, hasLength(2));
    expect(controller.isLoading.value, isTrue);
    expect(controller.error.value, isNull);

    repository.currentStream.add([salary, books]);

    await flushEvents();

    expect(controller.categories, hasLength(2));
    expect(controller.isLoading.value, isFalse);
    expect(controller.error.value, isNull);
  });

  // TEST 5: Successful add and reactivation results.
  test('returns created and reactivated results', () async {
    final created = await controller.addCategory(
      name: 'Books',
      type: TransactionType.expense,
      iconKey: 'tag',
    );

    expect(created, AddCategoryResult.created);
    expect(controller.isSaving.value, isFalse);
    expect(controller.writeError.value, isNull);

    repository.addResult = AddCategoryResult.reactivated;

    final restored = await controller.addCategory(
      name: 'Books',
      type: TransactionType.expense,
      iconKey: 'tag',
    );

    expect(restored, AddCategoryResult.reactivated);
  });

  // TEST 6: Business validation errors.
  test('displays business validation errors', () async {
    repository.writeFailure = ArgumentError('Category already exists.');

    final result = await controller.addCategory(
      name: 'Books',
      type: TransactionType.expense,
      iconKey: 'tag',
    );

    expect(result, isNull);
    expect(controller.writeError.value, 'Category already exists.');
    expect(controller.isSaving.value, isFalse);
    expect(controller.error.value, isNull);
  });

  // TEST 7: Repository failure.
  test('handles repository errors with a friendly message', () async {
    repository.writeFailure = RepositoryException(
      operation: 'addCategory',
      kind: RepositoryFailureKind.storage,
      cause: StateError('Simulated storage failure'),
    );

    final result = await controller.addCategory(
      name: 'Books',
      type: TransactionType.expense,
      iconKey: 'tag',
    );

    expect(result, isNull);
    expect(
      controller.writeError.value,
      'Could not save category. Please retry.',
    );
    expect(controller.isSaving.value, isFalse);
  });

  // TEST 8: Prevent duplicate submissions.
  test('prevents multiple simultaneous add operations', () async {
    repository.pendingAdd = Completer<AddCategoryResult>();

    final first = controller.addCategory(
      name: 'Books',
      type: TransactionType.expense,
      iconKey: 'tag',
    );

    expect(controller.isSaving.value, isTrue);

    final second = await controller.addCategory(
      name: 'Books',
      type: TransactionType.expense,
      iconKey: 'tag',
    );

    expect(second, isNull);
    expect(repository.addCalls, 1);

    repository.pendingAdd!.complete(AddCategoryResult.created);

    expect(await first, AddCategoryResult.created);
    expect(controller.isSaving.value, isFalse);
  });

  // TEST 9: Rename and deactivate results.
  test('returns correct rename and deactivate outcomes', () async {
    expect(
      await controller.renameCategory(id: 'books', name: 'Education'),
      isTrue,
    );

    expect(await controller.deactivateCategory('books'), isTrue);

    repository.writeFailure = ArgumentError('Default category is protected.');

    expect(
      await controller.renameCategory(id: 'salary', name: 'Income'),
      isFalse,
    );

    expect(await controller.deactivateCategory('salary'), isFalse);

    expect(controller.writeError.value, isNotNull);
    expect(controller.isSaving.value, isFalse);
  });

  // TEST 10: Subscription cleanup when controller closes.
  test('cancels subscription when controller is removed', () async {
    expect(repository.currentStream.hasListener, isTrue);

    await Get.delete<TypedCategoryController>(force: true);

    expect(controller.isClosed, isTrue);
    expect(repository.currentStream.hasListener, isFalse);
  });

  // TEST 11: Lifecycle protection during retry.
  test('does not resubscribe if closed during retry', () async {
    repository.currentStream.add([salary, books]);
    await flushEvents();

    // Simulate asynchronous cancellation cleanup.
    repository.cancellationGate = Completer<void>();

    final retry = controller.retry();

    // Remove the controller while retry is awaiting cleanup.
    await Get.delete<TypedCategoryController>(force: true);

    // Allow the cancellation cleanup to finish.
    repository.cancellationGate!.complete();

    await retry;

    expect(controller.isClosed, isTrue);

    // No new subscription should have been created.
    expect(repository.streams, hasLength(1));
  });
}
