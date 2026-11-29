import 'package:flutter_test/flutter_test.dart';
import 'package:violet_expense_tracker/domain/models/transaction.dart';
import 'package:violet_expense_tracker/domain/models/transaction_type.dart';
import 'package:violet_expense_tracker/domain/money/financial_effects.dart';

const _maxSigned64 = 9223372036854775807;
const _minSigned64 = -9223372036854775808;

Transaction _transaction(TransactionType type) => Transaction(
  id: 'transaction-1',
  accountId: 'cash',
  categoryId: type == TransactionType.income ? 'salary' : 'food',
  amountCents: 6000,
  type: type,
  date: DateTime(2026, 11, 28),
);

void main() {
  test('transaction type determines the sign of a positive stored amount', () {
    expect(signedEffectCents(_transaction(TransactionType.income)), 6000);
    expect(signedEffectCents(_transaction(TransactionType.expense)), -6000);
  });

  test('lifetime balance includes opening and monthly net excludes it', () {
    expect(
      currentBalanceCents(
        openingBalanceCents: 10000,
        lifetimeIncomeCents: 70000,
        lifetimeExpenseCents: 15000,
      ),
      65000,
    );
    expect(
      monthlyNetCents(monthlyIncomeCents: 70000, monthlyExpenseCents: 15000),
      55000,
    );
    expect(monthlyNetCents(monthlyIncomeCents: 0, monthlyExpenseCents: 1), -1);
    expect(monthlyNetCents(monthlyIncomeCents: 0, monthlyExpenseCents: 0), 0);
    expect(
      currentBalanceCents(
        openingBalanceCents: 0,
        lifetimeIncomeCents: 0,
        lifetimeExpenseCents: 5000,
      ),
      -5000,
    );
  });

  test('projects a first expense at zero and a later income', () {
    final afterExpense = projectedBalanceCents(
      currentCents: 0,
      newEffectCents: -5000,
    );
    expect(afterExpense, -5000);
    expect(
      requiresDeficitWarning(currentCents: 0, projectedCents: afterExpense),
      isTrue,
    );

    final afterIncome = projectedBalanceCents(
      currentCents: afterExpense,
      newEffectCents: 20000,
    );
    expect(afterIncome, 15000);
    expect(
      requiresDeficitWarning(
        currentCents: afterExpense,
        projectedCents: afterIncome,
      ),
      isFalse,
    );
  });

  test('projects a type-changing edit by reversing the old signed effect', () {
    final original = _transaction(TransactionType.expense);
    final edited = _transaction(TransactionType.income);
    expect(
      projectedBalanceCents(
        currentCents: 4000,
        oldEffectCents: signedEffectCents(original),
        newEffectCents: signedEffectCents(edited),
      ),
      16000,
    );
  });

  test('deleting income lowers the balance and deleting expense raises it', () {
    final withoutIncome = projectedBalanceCents(
      currentCents: 4000,
      oldEffectCents: 6000,
    );
    final withoutExpense = projectedBalanceCents(
      currentCents: 4000,
      oldEffectCents: -6000,
    );
    expect(withoutIncome, -2000);
    expect(withoutExpense, 10000);
    expect(
      requiresDeficitWarning(currentCents: 4000, projectedCents: withoutIncome),
      isTrue,
    );
    expect(
      requiresDeficitWarning(
        currentCents: 4000,
        projectedCents: withoutExpense,
      ),
      isFalse,
    );
  });

  test('warning requires a negative and worsening balance', () {
    const cases = [
      (10, -1, true),
      (0, -1, true),
      (-1, -2, true),
      (-2, -2, false),
      (-2, -1, false),
      (10, 0, false),
      (10, 1, false),
    ];
    for (final (current, projected, warning) in cases) {
      expect(
        requiresDeficitWarning(
          currentCents: current,
          projectedCents: projected,
        ),
        warning,
        reason: 'Current: $current, projected: $projected',
      );
    }
  });

  test('rejects overflow and underflow outside the signed 64-bit range', () {
    expect(
      () => currentBalanceCents(
        openingBalanceCents: 1,
        lifetimeIncomeCents: _maxSigned64,
        lifetimeExpenseCents: 0,
      ),
      throwsRangeError,
    );
    expect(
      () =>
          projectedBalanceCents(currentCents: _maxSigned64, newEffectCents: 1),
      throwsRangeError,
    );
    expect(
      () =>
          projectedBalanceCents(currentCents: _minSigned64, newEffectCents: -1),
      throwsRangeError,
    );
    expect(
      () =>
          projectedBalanceCents(currentCents: _minSigned64, oldEffectCents: 1),
      throwsRangeError,
    );
  });

  test('wide intermediates can still produce valid boundary results', () {
    expect(
      currentBalanceCents(
        openingBalanceCents: 1,
        lifetimeIncomeCents: _maxSigned64,
        lifetimeExpenseCents: 1,
      ),
      _maxSigned64,
    );
    expect(
      projectedBalanceCents(
        currentCents: _maxSigned64,
        oldEffectCents: -1,
        newEffectCents: -1,
      ),
      _maxSigned64,
    );
    expect(
      projectedBalanceCents(
        currentCents: _minSigned64,
        oldEffectCents: 1,
        newEffectCents: 1,
      ),
      _minSigned64,
    );
  });
}
