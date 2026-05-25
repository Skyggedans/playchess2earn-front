import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';
import 'package:playchess2earn/src/features/user/data/mappers/user_mapper.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

/// Public adapter: convert a REST `UserModel` into the `User` domain entity.
User decodeRestUser(UserModel model) => userModelToUser(model);

/// Public adapter: convert a STOMP `StompUserModel` into the `User` domain entity.
User decodeRealtimeUser(StompUserModel model) => stompUserModelToUser(model);
