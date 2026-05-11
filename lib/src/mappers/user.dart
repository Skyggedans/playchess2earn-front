import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/models/models.dart';

import 'user.auto_mappr.dart';

@AutoMappr([MapType<UserModel, User>(), MapType<StompUserModel, User>()])
class UserMapper extends $UserMapper {}
