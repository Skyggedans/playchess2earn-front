import 'package:playchess2earn/src/features/user/domain/repositories/user_repository.dart';

/// Saves the editable profile fields (Settings → Profile). Nullable fields
/// clear the stored value; the nickname is immutable in the UI but the
/// backend requires it on every update.
class UpdateProfileUseCase {
  const UpdateProfileUseCase({required this._repository});

  final UserRepository _repository;

  Future<void> call({
    required String nickname,
    String? country,
    String? bio,
    String? firstName,
    String? lastName,
  }) => _repository.update(
    nickname: nickname,
    country: country,
    bio: bio,
    firstName: firstName,
    lastName: lastName,
  );
}
