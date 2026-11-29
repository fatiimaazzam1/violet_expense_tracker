import 'package:flutter_test/flutter_test.dart';
import 'package:violet_expense_tracker/domain/money/usd_amount.dart';

void main() {
  test('parses approved decimal forms into exact positive cents', () {
    const examples = {
      '12': 1200,
      '12.3': 1230,
      '12.30': 1230,
      '.50': 50,
      '12.': 1200,
      ' 00012.01 ': 1201,
      '0.01': 1,
      '0.29': 29,
    };
    for (final MapEntry(:key, :value) in examples.entries) {
      expect(UsdAmount.parseTransaction(key), value, reason: key);
      expect(UsdAmount.parseOpeningBalance(key), value, reason: key);
    }
  });

  test('accepts zero only for the opening balance', () {
    for (final input in ['0', '0.0', '0.00', '.00']) {
      expect(UsdAmount.parseOpeningBalance(input), 0);
      expect(() => UsdAmount.parseTransaction(input), throwsRangeError);
    }
  });

  test('checks the maximum and rejects oversized digit strings', () {
    final parsers = [UsdAmount.parseTransaction, UsdAmount.parseOpeningBalance];
    for (final parse in parsers) {
      expect(parse('999999999.99'), 99999999999);
      expect(parse('${'0' * 200}999999999.99'), 99999999999);
      expect(() => parse('1000000000.00'), throwsRangeError);
      expect(() => parse('9' * 200), throwsRangeError);
    }
  });

  test('rejects malformed, signed, non-finite and over-precision input', () {
    const inputs = [
      '',
      ' ',
      '.',
      '12..3',
      '1. 2',
      '1\n2',
      '-1',
      '-0.00',
      '+1',
      r'$1.00',
      '1,000',
      '1e2',
      '0x10',
      'NaN',
      'Infinity',
      '1.001',
      '1.000',
    ];
    for (final input in inputs) {
      expect(
        () => UsdAmount.parseTransaction(input),
        throwsFormatException,
        reason: input,
      );
      expect(
        () => UsdAmount.parseOpeningBalance(input),
        throwsFormatException,
        reason: input,
      );
    }
  });

  test('formats signed cents and large totals with two fractional digits', () {
    const examples = {
      0: r'$0.00',
      1: r'$0.01',
      -1: r'-$0.01',
      1230: r'$12.30',
      99999999999: r'$999999999.99',
      100000000000: r'$1000000000.00',
      9223372036854775807: r'$92233720368547758.07',
      -9223372036854775808: r'-$92233720368547758.08',
    };
    for (final MapEntry(:key, :value) in examples.entries) {
      expect(UsdAmount.format(key), value);
    }
  });
}
