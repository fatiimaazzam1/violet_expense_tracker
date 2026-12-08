import 'package:decimal/decimal.dart';

abstract final class UsdAmount {
  static final Decimal maxAmount = Decimal.parse('999999999.99');
  //define acceceped format of monetay inputs
  static final _decimal = RegExp(r'^([0-9]*)(?:\.([0-9]{0,2}))?$');

  //Return a decimal amount for transaction
  static Decimal parseTransaction(String input) {
    final amount = _parseAmount(input);
    validateTransaction(amount);
    return amount; //returned inside the controller that call this method
  }

  //Return a decimal amount for opening balance
  static Decimal parseOpeningBalance(String input) {
    final amount = _parseAmount(input);
    validateOpeningBalance(amount);
    return amount;
  }

  //Transaction Validation
  static void validateTransaction(Decimal amount) {
    if (amount > maxAmount || amount <= Decimal.zero) {
      throw RangeError(
        'USD amount exceeds the individual limit or is not positive.',
      ); //throwing a range error if the amount exceeds the maximum allowed for an individual transaction
    }
    _validatePrecision(amount);
  }

  //OpeningBalance Validation
  static void validateOpeningBalance(Decimal amount) {
    if (amount > maxAmount || amount < Decimal.zero) {
      throw RangeError(
        'USD amount exceeds the individual limit or is not valid.',
      );
    }
    _validatePrecision(amount);
  }

  //Validate 2 decimal places.This is an internal helper used in validation methods
  static void _validatePrecision(Decimal amount) {
    if (amount.scale > 2) {
      throw RangeError('Enter a USD amount with up to two decimals.');
    } //signals a problem , does not display dialog or validation message
  }

  //Parse input string to decimal and validate the format. This is an internal helper used in parsing methods
  static Decimal _parseAmount(String input) {
    // Validates the input format and converts it to a Decimal value.
    final match = _decimal.firstMatch(
      input.trim(),
    ); //removes spaces from beginnning and the end
    final dollars =
        match?.group(1) ?? ''; //seperates the dollar from fractional digits
    final fraction = match?.group(2) ?? '';
    if (match == null || (dollars.isEmpty && fraction.isEmpty)) {
      throw FormatException(
        'Enter a USD amount with up to two decimals.',
      ); //throwing a format exception if the input is invalid or exceeds the allowed decimal places
    }
    final whole = dollars.isEmpty ? '0' : dollars;
    final decimalText = fraction.isEmpty ? whole : '$whole.$fraction';
    return Decimal.parse(decimalText);
  }

  //Formatting the amount from decimal to string and prepare monetary value for display
  //this is not exclusively used for transactions, but also for displaying amounts in the UI like Current Balance, Monthly net
  //handling negative amounts  inside format method
  static String format(Decimal amount) {
    final sign = amount < Decimal.zero
        ? '-'
        : ''; //determine whether we need to display a minus (from claculated amounts)
    final magnitude = amount
        .abs(); //take the amount without the minus to display the currency symbol afte minus
    return '$sign\$${magnitude.toStringAsFixed(2)}';
  }
}
