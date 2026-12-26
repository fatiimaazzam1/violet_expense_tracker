import 'package:decimal/decimal.dart';

import '../money/usd_amount.dart';

const cashAccountId = 'cash';

enum AccountType { cash }

final class Account {
  Account({
    required this.id,
    required this.name,
    required this.type,
    required this.openingBalance,
  }) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'An account ID is required.');
    }
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'An account name is required.');
    }
    UsdAmount.validateOpeningBalance(
      openingBalance,
    ); //calls constructor of UsdAmount to validate the opening balance
  }

  final String id;
  final String name;
  final AccountType type;
  final Decimal openingBalance;
}
