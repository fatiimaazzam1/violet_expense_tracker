import 'package:get/get.dart';

import '../controllers/settings_controller.dart';
import '../services/hive_service.dart';
import 'drift_repository_binding.dart';

class AppBinding extends Bindings {
  AppBinding(this._hiveService, this._settingsController, this._driftBinding);

  final HiveService _hiveService;
  final SettingsController _settingsController;
  final DriftRepositoryBinding _driftBinding;

  @override
  void dependencies() {
    _driftBinding.dependencies();
    Get.put<HiveService>(_hiveService, permanent: true);
    Get.put<SettingsController>(_settingsController, permanent: true);
  }
}
