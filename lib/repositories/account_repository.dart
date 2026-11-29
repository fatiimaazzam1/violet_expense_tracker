import '../domain/models/account.dart';

abstract interface class AccountRepository {
  Future<Account?> findCash();
}
