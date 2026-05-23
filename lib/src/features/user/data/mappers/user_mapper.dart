import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import 'user_mapper.auto_mappr.dart';

@AutoMappr([MapType<UserModel, User>(), MapType<StompUserModel, User>()])
class UserMapper extends $UserMapper {}

User userModelToUser(UserModel source) =>
    UserMapper().convert<UserModel, User>(source);

User stompUserModelToUser(StompUserModel source) =>
    UserMapper().convert<StompUserModel, User>(source);
