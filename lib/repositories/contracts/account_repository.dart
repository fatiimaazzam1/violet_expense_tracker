import 'package:decimal/decimal.dart';

import '../../domain/models/account.dart';

abstract interface class AccountRepository {
  Future<Account?> findCash();

  //Retrieves the Cash account after verifying that onboarding and account data are consistent.
  Future<Account?> readInitializedCash();

  //Creates the Cash account and completes onboarding atomically.
  Future<Account> initializeCash(Decimal openingBalance);
}
