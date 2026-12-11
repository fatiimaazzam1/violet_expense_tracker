import 'package:decimal/decimal.dart';
import 'package:violet_expense_tracker/domain/models/account.dart';
import 'package:violet_expense_tracker/repositories/contracts/account_repository.dart';

class FakeAccountRepository implements AccountRepository {
  FakeAccountRepository({required this.hasCash});

  final bool hasCash;

  @override
  Future<Account?> findCash() async => hasCash
      ? Account(
          id: 'cash',
          name: 'Cash',
          type: AccountType.cash,
          openingBalance: Decimal.parse('6.00'),
        )
      : null;

  @override
  Future<Account?> readInitializedCash() => findCash();

  @override
  Future<Account> initializeCash(Decimal openingBalance) async => Account(
    id: 'cash',
    name: 'Cash',
    type: AccountType.cash,
    openingBalance: openingBalance,
  );
}
