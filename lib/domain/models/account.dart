import '../money/usd_amount.dart';

enum AccountType { cash }

final class Account {
  Account({
    required this.id,
    required this.name,
    required this.type,
    required this.openingBalanceCents,
  }) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'An account ID is required.');
    }
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'An account name is required.');
    }
    UsdAmount.validateOpeningBalance(openingBalanceCents);
  }

  final String id;
  final String name;
  final AccountType type;
  final int openingBalanceCents;
}
