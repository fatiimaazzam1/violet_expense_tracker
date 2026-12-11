import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';

import '../../database/app_database.dart';
import '../../database/utils/storage_codes.dart';
import '../../domain/models/account.dart';
import '../../domain/money/usd_amount.dart';
import '../contracts/account_repository.dart';
import 'read_from_database.dart';
import 'row_mappers.dart';

final class DriftAccountRepository implements AccountRepository {
  DriftAccountRepository(this._database);

  final AppDatabase _database;

  @override
  Future<Account?> findCash() async {
    const operation = 'findCash';
    final row = await readFromDatabase(operation, _findCashRow);
    return row == null
        ? null
        : mapPersistedRow(
            operation,
            () => mapAccount(row),
          ); //handles the repo contract error handling and conversion to the domain model
  }

  Future<AccountRow?> _findCashRow() {
    final query = _database.select(_database.accounts)
      ..where((row) => row.id.equals(cashAccountId));
    return query.getSingleOrNull(); //handles database access
  }

  @override
  //read + consitency check
  Future<Account?> readInitializedCash() async {
    const operation = 'readInitializedCash';
    final row = await readFromDatabase(
      operation,
      () => _database.transaction(() => _readInitializationState(operation)),
    );
    return row == null
        ? null
        : mapPersistedRow(operation, () => mapAccount(row));
  }

  @override
  //create cash and update onboarding status +consitency check
  Future<Account> initializeCash(Decimal openingBalance) async {
    const operation = 'initializeCash';
    UsdAmount.validateOpeningBalance(openingBalance);
    final row = await runDatabaseOperation(
      operation,
      () => _database.transaction(() async {
        final existing = await _readInitializationState(operation);
        if (existing != null) return existing;

        final cash = await _database
            .into(_database.accounts)
            .insertReturning(
              AccountsCompanion.insert(
                id: cashAccountId,
                name: 'Cash',
                type: 'cash',
                openingBalance: openingBalance,
              ),
            );
        final updated =
            await (_database.update(_database.settings)..where(
                  (row) =>
                      row.id.equals(settingsId) &
                      row.onboardingCompleted.equals(false),
                ))
                .write(
                  const SettingsCompanion(onboardingCompleted: Value(true)),
                );
        if (updated != 1) {
          throw StateError('Could not update the onboarding setting.');
        }
        return cash;
      }),
    );
    return mapPersistedRow(operation, () => mapAccount(row));
  }

  //check consistency between cash and onboiarding
  Future<AccountRow?> _readInitializationState(String operation) async {
    final settings = await _database
        .customSelect(
          'SELECT onboarding_completed FROM settings WHERE id = ?',
          variables: [Variable(settingsId)],
          readsFrom: {_database.settings},
        )
        .getSingleOrNull();
    final cash = await _findCashRow();

    return mapPersistedRow(operation, () {
      if (settings == null) {
        throw const FormatException('Initialized Settings row is missing.');
      }

      final completed = settings.data['onboarding_completed'];
      if (completed is! int || (completed != 0 && completed != 1)) {
        throw const FormatException('Invalid onboarding completion flag.');
      }
      if ((completed == 1) != (cash != null)) {
        throw const FormatException(
          'Cash and onboarding state are inconsistent.',
        );
      }
      return cash;
    });
  }
}
