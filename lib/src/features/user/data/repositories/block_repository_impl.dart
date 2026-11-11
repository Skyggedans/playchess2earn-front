import 'package:playchess2earn/src/features/user/data/api/blocks_api.dart';
import 'package:playchess2earn/src/features/user/data/mappers/block_mapper.dart';
import 'package:playchess2earn/src/features/user/domain/entities/block.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/block_repository.dart';

class BlockRepositoryImpl implements BlockRepository {
  BlockRepositoryImpl({required this._api});

  final BlocksApi _api;

  @override
  Future<List<BlockedUser>> blocked() async {
    final models = await _api.blocked();

    return blockedUsersToEntities(models);
  }

  @override
  Future<void> block({required int userId}) async {
    await _api.block(userId: userId);
  }

  @override
  Future<void> unblock({required int userId}) async {
    await _api.unblock(userId: userId);
  }
}
