import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:violet_expense_tracker/domain/money/usd_amount.dart';

void main() {
  //organize related tests into groups for better readability and maintainability
  group('USD amount parsing', () {
    test('Accepts valid transaction amounts', () {
      expect(UsdAmount.parseTransaction('25.50'), Decimal.parse('25.50'));

      expect(UsdAmount.parseTransaction('25'), Decimal.parse('25'));

      expect(UsdAmount.parseTransaction('25.5'), Decimal.parse('25.50'));

      expect(UsdAmount.parseTransaction('.50'), Decimal.parse('0.50'));

      expect(UsdAmount.parseTransaction('12.'), Decimal.parse('12'));

      expect(UsdAmount.parseTransaction(' 25.50 '), Decimal.parse('25.50'));

      expect(UsdAmount.parseTransaction('0.01'), Decimal.parse('0.01'));
    });

    test('Accepts zero and positive opening balances', () {
      expect(UsdAmount.parseOpeningBalance('0.00'), Decimal.zero);

      expect(UsdAmount.parseOpeningBalance('100.25'), Decimal.parse('100.25'));
    });

    test('Rejects malformed monetary input', () {
      final invalidInputs = [
        '',
        ' ',
        '.',
        'abc',
        '-10',
        '+10',
        '10..50',
        'NaN',
        'Infinity',
        '1e3',
        '1,000',
        r'$25.50',
      ];
      //tests multiple invalid inputs for both transaction and opening balance
      for (final input in invalidInputs) {
        expect(() => UsdAmount.parseTransaction(input), throwsFormatException);

        expect(
          () => UsdAmount.parseOpeningBalance(input),
          throwsFormatException,
        );
      }
    });

    test('Rejects input with more than two decimal places', () {
      for (final input in ['25.567', '12.500', '0.001']) {
        expect(() => UsdAmount.parseTransaction(input), throwsFormatException);

        expect(
          () => UsdAmount.parseOpeningBalance(input),
          throwsFormatException,
        );
      }
    });

    test('Rejects zero transaction amount', () {
      expect(() => UsdAmount.parseTransaction('0.00'), throwsRangeError);
    });

    test('Accepts the maximum individual amount', () {
      final maximum = Decimal.parse('999999999.99');

      expect(UsdAmount.parseTransaction('999999999.99'), maximum);

      expect(UsdAmount.parseOpeningBalance('999999999.99'), maximum);
    });

    test('Rejects amounts above the individual limit', () {
      for (final input in ['1000000000.00', '999999999999999999999999999999']) {
        expect(() => UsdAmount.parseTransaction(input), throwsRangeError);

        expect(() => UsdAmount.parseOpeningBalance(input), throwsRangeError);
      }
    });
  });

  group('USD amount direct validation', () {
    test('Accepts valid Decimal values', () {
      expect(
        () => UsdAmount.validateTransaction(Decimal.parse('0.01')),
        returnsNormally,
      );

      expect(
        () => UsdAmount.validateOpeningBalance(Decimal.zero),
        returnsNormally, //verifies that the method completes without error
      );
    });

    test('Rejects invalid positive and non-negative ranges', () {
      expect(
        () => UsdAmount.validateTransaction(Decimal.zero),
        throwsRangeError,
      );

      expect(
        () => UsdAmount.validateTransaction(Decimal.parse('-10')),
        throwsRangeError,
      );

      expect(
        () => UsdAmount.validateOpeningBalance(Decimal.parse('-10')),
        throwsRangeError,
      );
    });

    test('Rejects Decimal values above the maximum', () {
      final amount = Decimal.parse('1000000000.00');

      expect(() => UsdAmount.validateTransaction(amount), throwsRangeError);

      expect(() => UsdAmount.validateOpeningBalance(amount), throwsRangeError);
    });

    test('Rejects Decimal values requiring more than two places', () {
      final amount = Decimal.parse('10.567');

      expect(() => UsdAmount.validateTransaction(amount), throwsRangeError);

      expect(() => UsdAmount.validateOpeningBalance(amount), throwsRangeError);
    });
  });

  group('USD amount formatting', () {
    test('Formats positive amounts with two decimal places', () {
      expect(UsdAmount.format(Decimal.parse('150.5')), r'$150.50');

      expect(UsdAmount.format(Decimal.parse('100')), r'$100.00');

      expect(UsdAmount.format(Decimal.parse('0.01')), r'$0.01');
    });

    test('Formats zero correctly', () {
      expect(UsdAmount.format(Decimal.zero), r'$0.00');
    });

    test('Formats negative calculated amounts', () {
      expect(UsdAmount.format(Decimal.parse('-50.75')), r'-$50.75');

      expect(UsdAmount.format(Decimal.parse('-0.01')), r'-$0.01');
    });

    test('Formats calculated totals above the individual limit', () {
      expect(UsdAmount.format(Decimal.parse('1200000000')), r'$1200000000.00');
    });
  });
}
