import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:get/get.dart';

import '../domain/money/financial_effects.dart';
import '../repositories/contracts/account_repository.dart';
import '../repositories/contracts/transaction_repository.dart';
import '../repositories/errors/repository_exception.dart';

// Coordinates one-time repository reads and exposes the Cash summary to Home.
class CashBalanceController extends GetxController {
  CashBalanceController(this._accounts, this._transactions);

  final AccountRepository _accounts;
  final TransactionRepository _transactions;

  final RxBool isLoading = true.obs;
  final RxBool isMissingAccount = false.obs;
  final Rxn<RepositoryFailureKind> loadError = Rxn<RepositoryFailureKind>();
  final Rxn<Decimal> balance = Rxn<Decimal>();
  final Rxn<Decimal> lifetimeIncome = Rxn<Decimal>();
  final Rxn<Decimal> lifetimeExpense = Rxn<Decimal>();

  @override
  void onInit() {
    super.onInit();
    unawaited(loadCashBalance());
  }

  Future<bool> loadCashBalance() async {
    isLoading.value = true;
    isMissingAccount.value = false;
    loadError.value = null;
    balance.value = null;
    lifetimeIncome.value = null;
    lifetimeExpense.value = null;

    try {
      final account = await _accounts.findCash();
      if (account == null) {
        isMissingAccount.value = true;
        return false;
      }
      //one time read not drift watch()
      final totals = await _transactions.getCashLifetimeTotals();
      if (totals == null) {
        isMissingAccount.value = true;
        return false;
      }

      lifetimeIncome.value = totals.income;
      lifetimeExpense.value = totals.expense;
      balance.value = currentBalance(
        openingBalance: account.openingBalance,
        lifetimeIncome: totals.income,
        lifetimeExpense: totals.expense,
      );
      return true;
    } on RepositoryException catch (failure) {
      loadError.value = failure.kind;
      return false;
    } finally {
      isLoading.value = false;
    }
  }
}
