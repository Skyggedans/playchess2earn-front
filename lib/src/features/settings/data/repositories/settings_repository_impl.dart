import 'package:playchess2earn/src/features/settings/data/api/settings_api.dart';
import 'package:playchess2earn/src/features/settings/data/mappers/settings_mapper.dart';
import 'package:playchess2earn/src/features/settings/domain/entities/user_settings.dart';
import 'package:playchess2earn/src/features/settings/domain/repositories/settings_repository.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl({required this._api});

  final SettingsApi _api;

  @override
  Future<UserSettings> get() async {
    final model = await _api.getSettings();

    return userSettingsModelToUserSettings(model);
  }

  @override
  Future<UserSettings> update(UserSettings settings) async {
    final model = await _api.updateSettings(
      settings: userSettingsToUserSettingsModel(settings),
    );

    return userSettingsModelToUserSettings(model);
  }
}
