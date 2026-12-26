import 'dart:async';

import 'package:get/get.dart';

import '../domain/models/transaction.dart';
import '../repositories/contracts/transaction_repository.dart';
import '../repositories/errors/repository_exception.dart';

class TransactionController extends GetxController {
  TransactionController(this._repository);

  final TransactionRepository _repository;
  StreamSubscription<List<Transaction>>? _subscription;

  final transactions = <Transaction>[].obs;
  final isLoading = true.obs;
  final error = RxnString();

  final isSaving = false.obs;
  final writeError = RxnString();
  final pendingConfirmation = Rxn<TransactionConfirmationRequired>();

  //Subscription start
  @override
  void onInit() {
    super.onInit();
    _subscribe();
  }

  void _subscribe() {
    try {
      _subscription = _repository.watchTransactions().listen(
        (rows) {
          transactions.assignAll(rows);
          error.value = null;
          isLoading.value = false;
        },
        onError: (Object failure) => _readFailed(),
        // An unexpected end also leaves history without live updates.
        onDone: _readFailed,
        cancelOnError: true,
      );
    } on RepositoryException {
      _readFailed();
    }
  }

  void _readFailed() {
    if (isClosed) return;
    error.value = 'Could not load transactions. Please retry.';
    isLoading.value = false;
  }

  Future<void> retry() async {
    if (isClosed || isLoading.value) return;
    isLoading.value = true;
    error.value = null;
    final previous = _subscription;
    _subscription = null;
    try {
      await previous?.cancel();
      if (!isClosed) _subscribe();
    } catch (_) {
      _readFailed();
    }
  }

  @override
  void onClose() {
    unawaited(_subscription?.cancel());
    super.onClose();
  }

  Future<TransactionWriteResult?> addTransaction(Transaction transaction) =>
      _write(() => _repository.addTransaction(transaction));

  Future<TransactionWriteResult?> updateTransaction(Transaction transaction) =>
      _write(() => _repository.updateTransaction(transaction));

  Future<TransactionWriteResult?> deleteTransaction(String id) =>
      _write(() => _repository.deleteTransaction(id));

  Future<TransactionWriteResult?> confirmTransaction(
    TransactionConfirmationRequired request,
  ) => _write(() => _repository.confirmTransaction(request), approval: request);

  void cancelConfirmation(TransactionConfirmationRequired request) {
    if (isClosed ||
        isSaving.value ||
        !identical(pendingConfirmation.value, request)) {
      return;
    }
    pendingConfirmation.value = null;
    writeError.value = null;
  }

  // Prevent unrelated writes while waiting for approval
  // Allow normal writes when no confirmation is pending
  // or allow confirmation of the exact pending request
  Future<TransactionWriteResult?> _write(
    Future<TransactionWriteResult> Function() submit, {
    TransactionConfirmationRequired? approval,
  }) async {
    //guard to prevent duplicate submission
    if (isClosed || isSaving.value) {
      return null;
    }

    // Ensure the user confirms the exact pending request
    // If a newer confirmation request replaces the old one,
    // an outdated dialog callback cannot approve it
    //confirmation is related to a specific request that need user to confirm it before saving th etransaction
    if (!identical(pendingConfirmation.value, approval)) return null;

    isSaving.value = true;
    writeError.value = null;
    try {
      final result = await submit();
      if (isClosed) return null;
      pendingConfirmation.value = result is TransactionConfirmationRequired
          ? result
          : null;
      return result;
    } on ArgumentError catch (failure) {
      if (!isClosed) {
        pendingConfirmation.value = null;
        writeError.value =
            failure.message?.toString() ?? 'Invalid transaction.';
      }
      return null;
    } on RepositoryException {
      // Keep the pending request available for an explicit retry.
      if (!isClosed) {
        writeError.value = 'Could not save transaction changes. Please retry.';
      }
      return null;
    } finally {
      if (!isClosed) isSaving.value = false;
    }
  }
}
