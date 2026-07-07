import 'package:playchess2earn/src/features/settings/domain/entities/user_settings.dart';

abstract interface class SettingsRepository {
  Future<UserSettings> get();

  /// Full replace: the whole settings object is saved on every change.
  Future<UserSettings> update(UserSettings settings);
}
