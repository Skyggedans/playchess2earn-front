import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/core/network/pagination/page.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';

part 'lobby.freezed.dart';

@Freezed(fromJson: false, toJson: false)
abstract class Lobby with _$Lobby {
  const factory Lobby({
    required String filteredTopic,
    required Page<Game, LobbySorting> page,
  }) = _Lobby;
}
