import 'package:playchess2earn/src/features/user/domain/repositories/user_repository.dart';

class RemoveAvatarUseCase {
  const RemoveAvatarUseCase({required this._repository});

  final UserRepository _repository;

  Future<void> call() => _repository.removeAvatar();
}
