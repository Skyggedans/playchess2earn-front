import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/user/data/models/follow.dart';
import 'package:playchess2earn/src/features/user/domain/entities/follow.dart';

import 'follow_mapper.auto_mappr.dart';

@AutoMappr([MapType<FollowCountsModel, FollowCounts>()])
class FollowMapper extends $FollowMapper {}

FollowCounts followCountsModelToEntity(FollowCountsModel source) =>
    FollowMapper().convert<FollowCountsModel, FollowCounts>(source);
