import '../../domain/models/app_settings.dart';

abstract interface class SettingsRepository {
  Future<AppSettings> getSettings();
}
