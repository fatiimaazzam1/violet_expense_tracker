import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:violet_expense_tracker/database/converters/decimal_converter.dart';

void main() {
  const converter = DecimalConverter();

  group('DecimalConverter', () {
    test('converts Decimal to exact storage text', () {
      expect(converter.toSql(Decimal.parse('25.5')), '25.50');
    });

    test('converts zero to storage text', () {
      expect(converter.toSql(Decimal.zero), '0.00');
    });

    test('converts stored text back to Decimal', () {
      expect(converter.fromSql('25.50'), Decimal.parse('25.50'));
    });

    test('preserves the maximum individual USD amount', () {
      expect(converter.toSql(Decimal.parse('999999999.99')), '999999999.99');
    });

    test('rejects excessive decimal precision', () {
      expect(() => converter.toSql(Decimal.parse('25.567')), throwsRangeError);
    });

    test('rejects invalid stored text', () {
      expect(() => converter.fromSql('abc'), throwsFormatException);
    });
  });
}
