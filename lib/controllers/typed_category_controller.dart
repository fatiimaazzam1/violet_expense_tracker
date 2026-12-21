import 'dart:async'; // To manage StreamSubscription.

import 'package:get/get.dart'; // GetxController and reactive variables.

import '../domain/models/category.dart';
import '../domain/models/add_category_result.dart';
import '../domain/models/transaction_type.dart';
import '../repositories/contracts/category_repository.dart';
import '../repositories/errors/repository_exception.dart';

class TypedCategoryController extends GetxController {
  TypedCategoryController(this._repository);

  // Depend on the repository abstraction, not the storage.
  final CategoryRepository _repository;

  // REACTIVE VARIABLES
  // Receives and holds the latest categories.
  final categories = <Category>[].obs; //empty list when app starts

  // Initially waiting for the first list from Drift.
  final isLoading = true.obs;

  // Stream error message, or null if there is no error.
  final error = RxnString();

  // Indicates whether a CRUD operation is in progress.
  final isSaving = false.obs;

  // Holds CRUD operation errors.
  final writeError = RxnString();

  // Connection between the repository stream and its listener.
  // Initially null because no subscription exists yet.
  StreamSubscription<List<Category>>? _subscription;

  // INCOME GETTER
  // Return only active income categories.
  //DATA already available in memory so no SQLITE communication here
  //Filtring data for presentation
  // (where) return an collection of data Iterable so we convert it to a speific List
  List<Category> get incomeCategories {
    return categories.where((category) {
      return category.type == TransactionType.income && category.isActive;
    }).toList();
  }

  // EXPENSE GETTER
  // Return only active expense categories.
  List<Category> get expenseCategories {
    return categories.where((category) {
      return category.type == TransactionType.expense && category.isActive;
    }).toList();
  }

  // SUBSCRIBE
  void _subscribeToCategories() {
    _subscription = _repository.watchCategories().listen(
      (data) {
        // Replace the RxList contents with the latest categories.
        categories.assignAll(data);

        // Data has arrived, so loading is finished.
        isLoading.value = false;

        // Clear any previous stream error.
        error.value = null;
      },
      onError: (Object failure) {
        // Update the UI state if the stream fails.
        isLoading.value = false;
        error.value = 'Could not load categories. Please retry.';
      },
      cancelOnError: true,
    );
  }

  // INITIALIZE CONTROLLER
  // Automatically called by GetX during initialization.
  @override
  void onInit() {
    super.onInit();

    // Subscribe once and receive updates continuously.
    _subscribeToCategories();
  }

  // CLOSE CONTROLLER
  // Called by GetX when the controller is removed.
  @override
  void onClose() {
    // Cancel the subscription to stop receiving stream events
    // and release its resources to prevent memory leaks.

    // cancel() returns Future<void> because resource cleanup
    // may take time to complete.

    // onClose() is synchronous, so we intentionally do not wait
    // for the asynchronous cleanup to finish.
    // unawaited() expresses this intention explicitly.
    unawaited(_subscription?.cancel());

    // Preserve the parent class cleanup behavior.
    super.onClose();
  }

  // RETRY LOADING CATEGORIES
  Future<void> retry() async {
    // Prevent duplicate retries or using a closed controller.
    if (isLoading.value || isClosed) return;

    // Show loading and remove the previous error.
    isLoading.value = true;
    error.value = null;

    try {
      // Wait for the old subscription's cleanup to finish
      // before creating a new subscription.
      await _subscription?.cancel();

      // Protect against GetX removing the controller
      // while this function was awaiting cleanup.
      if (isClosed) return;

      // Start listening again.
      // Loading finishes when the stream emits data or an error.
      _subscribeToCategories();
    } catch (failure) {
      // Do not update a closed controller.
      if (isClosed) return;

      // Retry failed, so stop loading and display an error.
      isLoading.value = false;
      error.value = 'Could not load categories. Please retry.';
    }
  }

  // ADD CATEGORY
  Future<AddCategoryResult?> addCategory({
    required String name,
    required TransactionType type,
    required String iconKey,
  }) async {
    // Prevent duplicate submissions or using a closed controller.
    if (isSaving.value || isClosed) return null;

    // Show saving state and clear the previous write error.
    isSaving.value = true;
    writeError.value = null;

    try {
      // Wait for the repository to complete the operation.
      final result = await _repository.addCategory(
        name: name,
        type: type,
        iconKey: iconKey,
      );

      // Return whether the category was created or reactivated.
      return result;
    } on ArgumentError catch (failure) {
      // Invalid input or violated business rule.
      if (!isClosed) {
        writeError.value = failure.message?.toString() ?? 'Invalid category.';
      }

      return null;
    } on RepositoryException {
      // Storage failure or invalid persisted data.
      if (!isClosed) {
        writeError.value = 'Could not save category. Please retry.';
      }

      return null;
    } finally {
      // Stop saving whether the operation succeeded or failed.
      if (!isClosed) {
        isSaving.value = false;
      }
    }
  }

  // RENAME CATEGORY
  // Return bool so the UI knows whether the operation succeeded.
  // The UI can then decide whether to close the dialog.
  Future<bool> renameCategory({
    required String id,
    required String name,
  }) async {
    // Prevent duplicate submissions or using a closed controller.
    if (isSaving.value || isClosed) return false;

    // Show saving state and clear previous write errors.
    isSaving.value = true;
    writeError.value = null;

    try {
      // Wait for the repository to complete the rename operation.
      await _repository.renameCategory(id: id, name: name);

      // The operation completed successfully.
      return true;
    } on ArgumentError catch (failure) {
      // Handle violated business rules.
      if (!isClosed) {
        writeError.value = failure.message?.toString() ?? 'Invalid category.';
      }

      return false;
    } on RepositoryException {
      // Handle repository failures.
      if (!isClosed) {
        writeError.value = 'Could not rename category. Please retry.';
      }

      return false;
    } finally {
      // Stop saving regardless of the operation's outcome.
      if (!isClosed) {
        isSaving.value = false;
      }
    }
  }

  // DEACTIVATE CATEGORY
  Future<bool> deactivateCategory(String id) async {
    // Prevent duplicate submissions or using a closed controller.
    if (isSaving.value || isClosed) return false;

    // Show saving state and clear the previous write error.
    isSaving.value = true;
    writeError.value = null;

    try {
      // Wait for the repository to complete the soft deletion.
      await _repository.deactivateCategory(id);

      // The operation completed successfully.
      return true;
    } on ArgumentError catch (failure) {
      // Handle invalid input or violated business rules.
      if (!isClosed) {
        writeError.value = failure.message?.toString() ?? 'Invalid category.';
      }

      return false;
    } on RepositoryException {
      // Handle storage failures or invalid persisted data.
      if (!isClosed) {
        writeError.value = 'Could not deactivate category. Please retry.';
      }

      return false;
    } finally {
      // Stop saving whether the operation succeeded or failed.
      if (!isClosed) {
        isSaving.value = false;
      }
    }
  }
}
