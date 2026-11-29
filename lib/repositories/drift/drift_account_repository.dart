import '../../database/app_database.dart';
import '../../database/storage_codes.dart';
import '../../domain/models/account.dart';
import '../account_repository.dart';
import 'read_from_database.dart';
import 'row_mappers.dart';

final class DriftAccountRepository implements AccountRepository {
  DriftAccountRepository(this._database);

  final AppDatabase _database;

  @override
  Future<Account?> findCash() async {
    const operation = 'findCash';
    final query = _database.select(_database.accounts)
      ..where((row) => row.id.equals(cashAccountId));
    final row = await readFromDatabase(operation, query.getSingleOrNull);
    return row == null
        ? null
        : mapPersistedRow(operation, () => mapAccount(row));
  }
}
