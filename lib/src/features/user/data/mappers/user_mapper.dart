import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/domain/enums/challenge_policy.dart';

import 'user_mapper.auto_mappr.dart';

@AutoMappr(
  [MapType<UserModel, User>(), MapType<StompUserModel, User>()],
  converters: [TypeConverter<String?, ChallengePolicy>(decodeChallengePolicy)],
)
class UserMapper extends $UserMapper {}

ChallengePolicy decodeChallengePolicy(String? wire) =>
    challengePolicyFromWire(wire);

User userModelToUser(UserModel source) =>
    UserMapper().convert<UserModel, User>(source);

User stompUserModelToUser(StompUserModel source) =>
    UserMapper().convert<StompUserModel, User>(source);
