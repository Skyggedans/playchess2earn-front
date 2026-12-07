// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/core/network/pagination/pagination.dart';

part 'players.freezed.dart';
part 'players.g.dart';

PlayersResponse deserializePlayersResponse(Map<String, dynamic> json) =>
    PlayersResponse.fromJson(json);

PlayersStatsModel deserializePlayersStatsModel(Map<String, dynamic> json) =>
    PlayersStatsModel.fromJson(json);

/// Wire presence value — mirrors the backend `PlayerPresence`.
enum PlayerModelPresence { ONLINE, IDLE, PLAYING, OFFLINE }

/// Wire model for the leaderboard hero counts — mirrors the backend `PlayersStatsDto`.
///
/// [gamesPlaying] and [lobbyOpen] arrived with EG-802 and are optional, so the
/// client still reads a server from before them; null hides that count.
@Freezed(copyWith: false, equal: false)
abstract class PlayersStatsModel with _$PlayersStatsModel {
  const factory PlayersStatsModel({
    required int total,
    required int online,
    int? gamesPlaying,
    int? lobbyOpen,
  }) = _PlayersStatsModel;

  factory PlayersStatsModel.fromJson(Map<String, dynamic> json) =>
      _$PlayersStatsModelFromJson(json);
}

/// Wire model for one leaderboard row — mirrors the backend `PlayerDto`.
@Freezed(copyWith: false, equal: false)
abstract class PlayerModel with _$PlayerModel {
  const factory PlayerModel({
    required int id,
    required String nickname,
    String? avatarUrl,
    String? country,
    int? rating,
    @Default(0) int trend,
    String? title,
    String? backerBadgeLabel,
    String? backerBadgeIcon,
    @Default(false) bool isBot,
    int? joinedAt,
    required int games,
    required int wins,
    required int draws,
    required int losses,
    required int winPct,
    @Default(0) double earned,
    double? avgStake,
    @Default(<String>[]) List<String> streak,
    required PlayerModelPresence presence,
    String? currentGameId,
    required bool following,
    @Default(true) bool canChallenge,
  }) = _PlayerModel;

  factory PlayerModel.fromJson(Map<String, dynamic> json) =>
      _$PlayerModelFromJson(json);
}

/// Wire model for a page of the leaderboard — mirrors the backend `PlayersResponseDto`.
@Freezed(copyWith: false, equal: false, fromJson: true, toJson: false)
abstract class PlayersResponse with _$PlayersResponse {
  const factory PlayersResponse({required PageModel<PlayerModel> page}) =
      _PlayersResponse;

  factory PlayersResponse.fromJson(Map<String, dynamic> json) =>
      _$PlayersResponseFromJson(json);
}
