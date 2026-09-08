// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/players/data/models/players.dart';

part 'players_presence.freezed.dart';
part 'players_presence.g.dart';

/// Wire model for one presence change — mirrors the backend `PlayerPresenceRowDto`.
@Freezed(copyWith: false, equal: false)
abstract class PlayerPresenceRowModel with _$PlayerPresenceRowModel {
  const factory PlayerPresenceRowModel({
    required int userId,
    required PlayerModelPresence presence,
    String? gameId,
  }) = _PlayerPresenceRowModel;

  factory PlayerPresenceRowModel.fromJson(Map<String, dynamic> json) =>
      _$PlayerPresenceRowModelFromJson(json);
}

/// Wire model for a batch of presence changes — mirrors `PlayersPresenceDto`.
///
/// A batch rather than one frame per player: the server's idle sweep turns many
/// rows over at once, and the page applies them as a single patch.
@Freezed(copyWith: false, equal: false)
abstract class PlayersPresenceModel with _$PlayersPresenceModel {
  const factory PlayersPresenceModel({
    @Default(<PlayerPresenceRowModel>[]) List<PlayerPresenceRowModel> changes,
  }) = _PlayersPresenceModel;

  factory PlayersPresenceModel.fromJson(Map<String, dynamic> json) =>
      _$PlayersPresenceModelFromJson(json);
}
