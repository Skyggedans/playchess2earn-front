import 'package:playchess2earn/src/features/user/domain/repositories/block_repository.dart';

class UnblockUserUseCase {
  const UnblockUserUseCase({required this._repository});

  final BlockRepository _repository;

  Future<void> call({required int userId}) =>
      _repository.unblock(userId: userId);
}
