import 'package:playchess2earn/src/features/user/domain/repositories/user_repository.dart';

class UploadAvatarUseCase {
  const UploadAvatarUseCase({required this._repository});

  final UserRepository _repository;

  Future<String> call({
    required List<int> bytes,
    required String filename,
    required String contentType,
  }) => _repository.uploadAvatar(
    bytes: bytes,
    filename: filename,
    contentType: contentType,
  );
}
