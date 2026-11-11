import 'package:playchess2earn/src/features/user/domain/entities/block.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/block_repository.dart';

class GetBlockedUsersUseCase {
  const GetBlockedUsersUseCase({required this._repository});

  final BlockRepository _repository;

  Future<List<BlockedUser>> call() => _repository.blocked();
}
