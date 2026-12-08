import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:violet_expense_tracker/domain/money/usd_amount.dart';

void main() {
  test('Decimal addition is exact', () {
    final first = Decimal.parse('0.1');
    final second = Decimal.parse('0.2');

    final result = first + second;

    expect(result, Decimal.parse('0.3'));
  });
  //Financial calculation is exact
  test('Financial calculation is exact', () {
    final openingBalance = Decimal.parse('100.25');
    final income = Decimal.parse('50.50');
    final expense = Decimal.parse('20.15');

    final expectedBalance = openingBalance + income - expense;

    expect(expectedBalance, Decimal.parse('130.60'));
  });

  //USD amount parsing is correct
  test('USD amount parsing is correct', () {
    final amount = UsdAmount.parseTransaction('25.50');
    expect(amount, Decimal.parse('25.50'));
  });

  test('USD amount opening balance parsing is correct', () {
    final amount = UsdAmount.parseOpeningBalance('0.00');
    expect(amount, Decimal.zero);
  });

  test('transaction rejects zero inputs', () {
    expect(() => UsdAmount.parseTransaction('0.00'), throwsRangeError);
  });
}
