import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:violet_expense_tracker/domain/models/account.dart';
import 'package:violet_expense_tracker/domain/models/app_settings.dart';
import 'package:violet_expense_tracker/domain/models/category.dart';
import 'package:violet_expense_tracker/domain/models/transaction.dart';
import 'package:violet_expense_tracker/domain/models/transaction_type.dart';
import 'package:violet_expense_tracker/domain/money/usd_amount.dart';

final _date = DateTime(2026, 11, 28);

Transaction _transaction({
  String id = 'transaction-1',
  Decimal? amount,
  String accountId = 'cash',
  String categoryId = 'books',
  TransactionType type = TransactionType.expense,
  String? note,
}) => Transaction(
  id: id,
  amount: amount ?? Decimal.parse('0.01'),
  type: type,
  accountId: accountId,
  categoryId: categoryId,
  date: _date,
  note: note,
);

Category _category({
  String id = 'books',
  String name = 'Books',
  String iconKey = 'book',
  bool isActive = false,
}) => Category(
  id: id,
  name: name,
  type: TransactionType.expense,
  iconKey: iconKey,
  isDefault: false,
  isActive: isActive,
);

Account _cash(
  Decimal openingBalance, {
  String id = 'cash',
  String name = 'Cash',
}) => Account(
  id: id,
  name: name,
  type: AccountType.cash,
  openingBalance: openingBalance,
);

void main() {
  group('Transaction', () {
    test('preserves its links, date and optional note', () {
      final transaction = _transaction(note: 'Lunch');

      expect(transaction.id, 'transaction-1');
      expect(transaction.accountId, 'cash');
      expect(transaction.categoryId, 'books');
      expect(transaction.date, _date);
      expect(transaction.note, 'Lunch');
      expect(_transaction().note, isNull);
    });

    test('rejects blank identities and references', () {
      expect(() => _transaction(id: ' '), throwsArgumentError);
      expect(() => _transaction(accountId: ''), throwsArgumentError);
      expect(() => _transaction(categoryId: ' '), throwsArgumentError);
    });

    test(
      'requires positive amounts within the individual limit for both types',
      () {
        final invalidAmounts = [
          Decimal.parse('-0.01'),
          Decimal.zero,
          UsdAmount.maxAmount + Decimal.parse('0.01'),
        ];

        for (final type in TransactionType.values) {
          for (final amount in invalidAmounts) {
            expect(
              () => _transaction(amount: amount, type: type),
              throwsRangeError,
            );
          }

          expect(_transaction(type: type).amount, Decimal.parse('0.01'));

          expect(
            _transaction(amount: UsdAmount.maxAmount, type: type).amount,
            Decimal.parse('999999999.99'),
          );
        }
      },
    );

    test('rejects excessive monetary precision for both types', () {
      for (final type in TransactionType.values) {
        expect(
          () => _transaction(amount: Decimal.parse('25.567'), type: type),
          throwsRangeError,
        );
      }
    });
  });

  group('Category', () {
    test('an inactive category still supplies its historical reference', () {
      final category = _category();

      final transaction = _transaction(
        categoryId: category.id,
        type: category.type,
      );

      expect(category.isActive, isFalse);
      expect(category.isDefault, isFalse);
      expect(category.iconKey, 'book');
      expect(transaction.categoryId, category.id);
      expect(transaction.type, category.type);
    });

    test(
      'category labels can be represented under the same stable identity',
      () {
        final original = _category(isActive: true);

        final updated = _category(name: 'Reading', isActive: true);

        final transaction = _transaction(categoryId: original.id);

        expect(original.name, 'Books');
        expect(updated.name, 'Reading');
        expect(updated.id, transaction.categoryId);
        expect(updated.type, original.type);
        expect(updated.iconKey, original.iconKey);
        expect(updated.isDefault, original.isDefault);
        expect(updated.isActive, original.isActive);
      },
    );

    test('requires a nonblank ID, name and icon', () {
      expect(() => _category(id: ' '), throwsArgumentError);
      expect(() => _category(name: ' '), throwsArgumentError);
      expect(() => _category(iconKey: ' '), throwsArgumentError);
    });
  });

  group('Account', () {
    test('Cash accepts zero and the maximum opening balance', () {
      expect(_cash(Decimal.zero).type, AccountType.cash);

      expect(_cash(Decimal.zero).openingBalance, Decimal.zero);

      expect(
        _cash(UsdAmount.maxAmount).openingBalance,
        Decimal.parse('999999999.99'),
      );
    });

    test('rejects blank identity fields and invalid opening amounts', () {
      expect(() => _cash(Decimal.zero, id: ' '), throwsArgumentError);

      expect(() => _cash(Decimal.zero, name: ' '), throwsArgumentError);

      expect(() => _cash(Decimal.parse('-0.01')), throwsRangeError);

      expect(
        () => _cash(UsdAmount.maxAmount + Decimal.parse('0.01')),
        throwsRangeError,
      );
    });

    test('rejects excessive opening balance precision', () {
      expect(() => _cash(Decimal.parse('100.567')), throwsRangeError);
    });
  });

  group('AppSettings', () {
    test('starts in light mode with USD and no configured rate', () {
      final settings = AppSettings();

      expect(settings.theme, ThemePreference.light);
      expect(settings.reportingCurrency, ReportingCurrency.usd);
      expect(settings.lbpPerUsd, isNull);
      expect(settings.onboardingCompleted, isFalse);
    });

    test('stores a positive exact rate with either reporting currency', () {
      for (final currency in ReportingCurrency.values) {
        final settings = AppSettings(
          theme: ThemePreference.dark,
          reportingCurrency: currency,
          lbpPerUsd: Decimal.parse('89500.50'),
          onboardingCompleted: true,
        );

        expect(settings.theme, ThemePreference.dark);
        expect(settings.reportingCurrency, currency);
        expect(settings.lbpPerUsd, Decimal.parse('89500.50'));
        expect(settings.onboardingCompleted, isTrue);
      }
    });

    test('rejects invalid rates and requires a configured rate for LBP', () {
      expect(() => AppSettings(lbpPerUsd: Decimal.zero), throwsRangeError);

      expect(
        () => AppSettings(lbpPerUsd: Decimal.parse('-0.01')),
        throwsRangeError,
      );

      expect(
        () => AppSettings(reportingCurrency: ReportingCurrency.lbp),
        throwsArgumentError,
      );
    });
  });
}
