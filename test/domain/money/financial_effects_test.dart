import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:violet_expense_tracker/domain/models/transaction.dart';
import 'package:violet_expense_tracker/domain/models/transaction_type.dart';
import 'package:violet_expense_tracker/domain/money/financial_effects.dart';

void main() {
  group('Signed financial effects', () {
    test('Income contributes positively', () {
      final transaction = Transaction(
        id: 't1',
        amount: Decimal.parse('50.50'),
        type: TransactionType.income,
        accountId: 'cash',
        categoryId: 'salary',
        date: DateTime(2026, 12, 6),
      );

      expect(signedEffect(transaction), Decimal.parse('50.50'));
    });

    test('Expense contributes negatively', () {
      final transaction = Transaction(
        id: 't2',
        amount: Decimal.parse('50.50'),
        type: TransactionType.expense,
        accountId: 'cash',
        categoryId: 'food',
        date: DateTime(2026, 12, 6),
      );

      expect(signedEffect(transaction), Decimal.parse('-50.50'));

      // The original amount remains positive.
      expect(transaction.amount, Decimal.parse('50.50'));
    });
  });

  group('Current balance', () {
    test('Includes opening balance and lifetime totals', () {
      expect(
        currentBalance(
          openingBalance: Decimal.parse('100.25'),
          lifetimeIncome: Decimal.parse('50.50'),
          lifetimeExpense: Decimal.parse('20.15'),
        ),
        Decimal.parse('130.60'),
      );
    });

    test('Returns opening balance when there are no transactions', () {
      expect(
        currentBalance(
          openingBalance: Decimal.parse('100'),
          lifetimeIncome: Decimal.zero,
          lifetimeExpense: Decimal.zero,
        ),
        Decimal.parse('100'),
      );
    });

    test('Allows a negative balance', () {
      expect(
        currentBalance(
          openingBalance: Decimal.zero,
          lifetimeIncome: Decimal.zero,
          lifetimeExpense: Decimal.parse('50'),
        ),
        Decimal.parse('-50'),
      );
    });

    test('Supports totals above the individual amount limit', () {
      expect(
        currentBalance(
          openingBalance: Decimal.parse('600000000'),
          lifetimeIncome: Decimal.parse('600000000'),
          lifetimeExpense: Decimal.zero,
        ),
        Decimal.parse('1200000000'),
      );
    });

    test('Supports results beyond the previous 64-bit cents limit', () {
      expect(
        currentBalance(
          openingBalance: Decimal.zero,
          lifetimeIncome: Decimal.parse('92233720368547758.08'),
          lifetimeExpense: Decimal.zero,
        ),
        Decimal.parse('92233720368547758.08'),
      );
    });
  });

  group('Monthly net', () {
    test('Subtracts monthly expenses from monthly income', () {
      expect(
        monthlyNet(
          monthlyIncome: Decimal.parse('500.50'),
          monthlyExpense: Decimal.parse('200.25'),
        ),
        Decimal.parse('300.25'),
      );
    });

    test('Allows negative monthly net', () {
      expect(
        monthlyNet(
          monthlyIncome: Decimal.parse('100'),
          monthlyExpense: Decimal.parse('150'),
        ),
        Decimal.parse('-50'),
      );
    });

    test('Returns zero when there are no monthly transactions', () {
      expect(
        monthlyNet(monthlyIncome: Decimal.zero, monthlyExpense: Decimal.zero),
        Decimal.zero,
      );
    });
  });

  group('Projected balance', () {
    test('Adding income increases balance', () {
      expect(
        projectedBalance(
          current: Decimal.parse('100'),
          newEffect: Decimal.parse('50'),
        ),
        Decimal.parse('150'),
      );
    });

    test('Adding expense decreases balance', () {
      expect(
        projectedBalance(
          current: Decimal.parse('100'),
          newEffect: Decimal.parse('-50'),
        ),
        Decimal.parse('50'),
      );
    });

    test('First expense can create a negative balance', () {
      expect(
        projectedBalance(
          current: Decimal.zero,
          newEffect: Decimal.parse('-50'),
        ),
        Decimal.parse('-50'),
      );
    });

    test('Editing an expense reverses the old effect', () {
      expect(
        projectedBalance(
          current: Decimal.parse('100'),
          oldEffect: Decimal.parse('-20'),
          newEffect: Decimal.parse('-30'),
        ),
        Decimal.parse('90'),
      );
    });

    test('Editing an income reverses the old effect', () {
      expect(
        projectedBalance(
          current: Decimal.parse('200'),
          oldEffect: Decimal.parse('100'),
          newEffect: Decimal.parse('150'),
        ),
        Decimal.parse('250'),
      );
    });

    test('Changing expense to income recalculates balance', () {
      expect(
        projectedBalance(
          current: Decimal.parse('40'),
          oldEffect: Decimal.parse('-60'),
          newEffect: Decimal.parse('60'),
        ),
        Decimal.parse('160'),
      );
    });

    test('Changing income to expense recalculates balance', () {
      expect(
        projectedBalance(
          current: Decimal.parse('100'),
          oldEffect: Decimal.parse('50'),
          newEffect: Decimal.parse('-50'),
        ),
        Decimal.zero,
      );
    });

    test('Deleting an income decreases balance', () {
      expect(
        projectedBalance(
          current: Decimal.parse('100'),
          oldEffect: Decimal.parse('30'),
        ),
        Decimal.parse('70'),
      );
    });

    test('Deleting an expense increases balance', () {
      expect(
        projectedBalance(
          current: Decimal.parse('100'),
          oldEffect: Decimal.parse('-30'),
        ),
        Decimal.parse('130'),
      );
    });

    test('Missing effects contribute zero', () {
      expect(
        projectedBalance(current: Decimal.parse('100')),
        Decimal.parse('100'),
      );
    });
  });

  group('Deficit warning', () {
    test('Warns when balance becomes negative', () {
      expect(
        requiresDeficitWarning(
          current: Decimal.parse('100'),
          projected: Decimal.parse('-20'),
        ),
        isTrue,
      );
    });

    test('Warns when first expense creates a deficit', () {
      expect(
        requiresDeficitWarning(
          current: Decimal.zero,
          projected: Decimal.parse('-50'),
        ),
        isTrue,
      );
    });

    test('Warns when an existing deficit worsens', () {
      expect(
        requiresDeficitWarning(
          current: Decimal.parse('-50'),
          projected: Decimal.parse('-80'),
        ),
        isTrue,
      );
    });

    test('Does not warn when deficit improves', () {
      expect(
        requiresDeficitWarning(
          current: Decimal.parse('-50'),
          projected: Decimal.parse('-20'),
        ),
        isFalse,
      );
    });

    test('Does not warn when deficit stays unchanged', () {
      expect(
        requiresDeficitWarning(
          current: Decimal.parse('-50'),
          projected: Decimal.parse('-50'),
        ),
        isFalse,
      );
    });

    test('Does not warn when projected balance is positive', () {
      expect(
        requiresDeficitWarning(
          current: Decimal.parse('100'),
          projected: Decimal.parse('50'),
        ),
        isFalse,
      );
    });

    test('Does not warn when projected balance is zero', () {
      expect(
        requiresDeficitWarning(
          current: Decimal.parse('100'),
          projected: Decimal.zero,
        ),
        isFalse,
      );
    });
  });
}
