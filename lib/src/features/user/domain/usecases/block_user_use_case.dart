import 'package:playchess2earn/src/features/user/domain/repositories/block_repository.dart';

class BlockUserUseCase {
  const BlockUserUseCase({required this._repository});

  final BlockRepository _repository;

  Future<void> call({required int userId}) => _repository.block(userId: userId);
}
