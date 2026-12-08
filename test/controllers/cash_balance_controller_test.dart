import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:violet_expense_tracker/controllers/cash_balance_controller.dart';
import 'package:violet_expense_tracker/domain/models/account.dart';
import 'package:violet_expense_tracker/domain/models/transaction.dart';
import 'package:violet_expense_tracker/repositories/contracts/account_repository.dart';
import 'package:violet_expense_tracker/repositories/contracts/transaction_repository.dart';
import 'package:violet_expense_tracker/repositories/errors/repository_exception.dart';

void main() {
  test('loads exact lifetime totals and calculates the Cash balance', () async {
    final accounts = _FakeAccountRepository(_cashAccount());
    final transactions = _FakeTransactionRepository(
      totals: (income: Decimal.parse('10.25'), expense: Decimal.parse('2.50')),
    );
    final controller = CashBalanceController(accounts, transactions);

    expect(await controller.loadCashBalance(), isTrue);

    expect(controller.balance.value, Decimal.parse('13.75'));
    expect(controller.lifetimeIncome.value, Decimal.parse('10.25'));
    expect(controller.lifetimeExpense.value, Decimal.parse('2.50'));
    expect(controller.isLoading.value, isFalse);
    expect(controller.loadError.value, isNull);
    expect(controller.isMissingAccount.value, isFalse);
    expect(accounts.calls, 1);
    expect(transactions.calls, 1);
  });

  test('exposes repository failures and allows retry', () async {
    final accounts = _FakeAccountRepository(_cashAccount());
    final transactions = _FakeTransactionRepository(
      failure: const RepositoryException(
        operation: 'getCashLifetimeTotals',
        kind: RepositoryFailureKind.storage,
        cause: 'Simulated database failure',
      ),
    );
    final controller = CashBalanceController(accounts, transactions);

    expect(await controller.loadCashBalance(), isFalse);

    expect(controller.loadError.value, RepositoryFailureKind.storage);
    expect(controller.isLoading.value, isFalse);
    expect(controller.isMissingAccount.value, isFalse);
    expect(controller.balance.value, isNull);

    transactions.failure = null;
    expect(await controller.loadCashBalance(), isTrue);
    expect(controller.balance.value, Decimal.parse('6.00'));
    expect(controller.loadError.value, isNull);
  });

  test('reports a missing Cash account without requesting totals', () async {
    final accounts = _FakeAccountRepository(null);
    final transactions = _FakeTransactionRepository();
    final controller = CashBalanceController(accounts, transactions);

    expect(await controller.loadCashBalance(), isFalse);

    expect(controller.isMissingAccount.value, isTrue);
    expect(controller.loadError.value, isNull);
    expect(controller.balance.value, isNull);
    expect(accounts.calls, 1);
    expect(transactions.calls, 0);
  });
}

Account _cashAccount() => Account(
  id: 'cash',
  name: 'Cash',
  type: AccountType.cash,
  openingBalance: Decimal.parse('6.00'),
);

class _FakeAccountRepository implements AccountRepository {
  _FakeAccountRepository(this.account);

  final Account? account;
  int calls = 0;

  @override
  Future<Account?> findCash() async {
    calls++;
    return account;
  }

  @override
  Future<Account?> readInitializedCash() async => account;

  @override
  Future<Account> initializeCash(Decimal openingBalance) async => Account(
    id: 'cash',
    name: 'Cash',
    type: AccountType.cash,
    openingBalance: openingBalance,
  );
}

class _FakeTransactionRepository implements TransactionRepository {
  _FakeTransactionRepository({CashLifetimeTotals? totals, this.failure})
    : totals = totals ?? (income: Decimal.zero, expense: Decimal.zero);

  CashLifetimeTotals? totals;
  Object? failure;
  int calls = 0;

  @override
  Future<Transaction?> findById(String id) async => null;

  @override
  Future<CashLifetimeTotals?> getCashLifetimeTotals() async {
    calls++;
    if (failure != null) {
      throw failure!;
    }
    return totals;
  }
}
