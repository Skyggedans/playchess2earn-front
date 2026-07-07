import 'package:playchess2earn/src/features/settings/domain/entities/user_settings.dart';
import 'package:playchess2earn/src/features/settings/domain/repositories/settings_repository.dart';

class UpdateUserSettingsUseCase {
  const UpdateUserSettingsUseCase({required this._repository});

  final SettingsRepository _repository;

  Future<UserSettings> call({required UserSettings settings}) =>
      _repository.update(settings);
}
