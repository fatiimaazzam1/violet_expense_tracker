/// Parses and formats authoritative USD amounts without floating point.
abstract final class UsdAmount {
  static const int maxIndividualCents = 99999999999;

  static final _decimal = RegExp(
    r'^([0-9]*)(?:\.([0-9]{0,2}))?$',
  ); //accepts valid decimal numbers with up to two decimal places, capturing the whole number and fractional parts separately
  static final _leadingZeroes = RegExp(
    r'^0+',
  ); //matches leading zeroes in a string, used to remove unnecessary zeroes from the parsed amount

  static int parseTransaction(String input) {
    final cents = _parseCents(
      input,
    ); //private method to parse the input string into cents
    validateTransaction(cents);
    return cents;
  }

  static int parseOpeningBalance(String input) {
    final cents = _parseCents(
      input,
    ); //shared parsing logic for both transaction and opening balance
    validateOpeningBalance(cents);
    return cents;
  }

  static void validateTransaction(int cents) {
    RangeError.checkValueInInterval(cents, 1, maxIndividualCents, 'cents');
  }

  static void validateOpeningBalance(int cents) {
    RangeError.checkValueInInterval(cents, 0, maxIndividualCents, 'cents');
  }

  static int _parseCents(String input) {
    final match = _decimal.firstMatch(input.trim());
    final dollars = match?.group(1) ?? '';
    final fraction = match?.group(2) ?? '';
    if (match == null || (dollars.isEmpty && fraction.isEmpty)) {
      throw const FormatException(
        'Enter a USD amount with up to two decimals.',
      ); //throwing a format exception if the input is invalid or exceeds the allowed decimal places
    }

    final digits = '$dollars${fraction.padRight(2, '0')}'.replaceFirst(
      _leadingZeroes,
      '',
    ); //padding the fractional part to ensure two decimal places and add missing fractional zeros and checks the number of digits to ensure it does not exceed the maximum allowed cents for an individual transaction or opening balance before calling int.parse()
    if (digits.length > maxIndividualCents.toString().length) {
      throw RangeError('USD amount exceeds the individual limit.');
    } //amount exceeds the individual limit, throw a range error
    return digits.isEmpty ? 0 : int.parse(digits);
  }

  //Formats a signed amount, including totals above the individual limit.
  static String format(int cents) {
    // Widen before taking the magnitude of the minimum signed integer.
    final magnitude = BigInt.from(cents).abs();
    final centsPerDollar = BigInt.from(100);
    final dollars = magnitude ~/ centsPerDollar;
    final fraction = (magnitude % centsPerDollar).toString().padLeft(2, '0');
    final sign = cents < 0 ? '-' : '';
    return '$sign\$$dollars.$fraction';
  }
}
