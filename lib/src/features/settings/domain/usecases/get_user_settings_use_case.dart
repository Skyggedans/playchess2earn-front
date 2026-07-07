import 'package:playchess2earn/src/features/settings/domain/entities/user_settings.dart';
import 'package:playchess2earn/src/features/settings/domain/repositories/settings_repository.dart';

class GetUserSettingsUseCase {
  const GetUserSettingsUseCase({required this._repository});

  final SettingsRepository _repository;

  Future<UserSettings> call() => _repository.get();
}
