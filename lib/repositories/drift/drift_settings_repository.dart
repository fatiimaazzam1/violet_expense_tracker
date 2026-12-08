import '../../database/app_database.dart';
import '../../database/utils/storage_codes.dart';
import '../../domain/models/app_settings.dart';
import '../contracts/settings_repository.dart';
import 'read_from_database.dart';
import 'row_mappers.dart';

final class DriftSettingsRepository implements SettingsRepository {
  DriftSettingsRepository(this._database);

  final AppDatabase _database;

  @override
  Future<AppSettings> getSettings() async {
    const operation = 'getSettings';
    final query = _database.select(_database.settings)
      ..where((row) => row.id.equals(settingsId));
    final row = await readFromDatabase(operation, query.getSingleOrNull);
    return mapPersistedRow(operation, () {
      if (row == null) {
        throw const FormatException('Initialized Settings row is missing.');
      }
      return mapSettings(row);
    });
  }
}
