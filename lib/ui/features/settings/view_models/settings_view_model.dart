import 'package:flutter/foundation.dart';

import 'package:smart_kitchen_alarm/data/repositories/settings_repository.dart';
import 'package:smart_kitchen_alarm/domain/models/app_settings.dart';

class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel({required SettingsRepository settingsRepository})
      : _repo = settingsRepository,
        _settings = settingsRepository.current;

  final SettingsRepository _repo;
  AppSettings _settings;
  AppSettings get settings => _settings;

  Future<void> update(AppSettings next) async {
    _settings = next;
    notifyListeners();
    await _repo.save(next);
  }
}
