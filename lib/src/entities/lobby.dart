import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/enums/enums.dart';

part 'lobby.freezed.dart';

@Freezed(fromJson: false, toJson: false)
abstract class Lobby with _$Lobby {
  const factory Lobby({
    required String filteredTopic,
    required Page<Game, LobbySorting> page,
  }) = _Lobby;
}
