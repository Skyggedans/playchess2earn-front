import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/user/data/models/block.dart';
import 'package:playchess2earn/src/features/user/domain/entities/block.dart';

import 'block_mapper.auto_mappr.dart';

@AutoMappr([MapType<BlockedUserModel, BlockedUser>()])
class BlockMapper extends $BlockMapper {}

List<BlockedUser> blockedUsersToEntities(List<BlockedUserModel> source) =>
    BlockMapper()
        .convertIterable<BlockedUserModel, BlockedUser>(source)
        .toList();
