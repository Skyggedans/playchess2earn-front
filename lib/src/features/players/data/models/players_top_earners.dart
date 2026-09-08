import 'package:freezed_annotation/freezed_annotation.dart';

part 'players_top_earners.freezed.dart';
part 'players_top_earners.g.dart';

PlayersTopEarnersModel deserializePlayersTopEarnersModel(
  Map<String, dynamic> json,
) => PlayersTopEarnersModel.fromJson(json);

/// Wire model for the weekly money rail — mirrors the backend
/// `PlayersTopEarnersDto`.
@Freezed(copyWith: false, equal: false)
abstract class PlayersTopEarnersModel with _$PlayersTopEarnersModel {
  const factory PlayersTopEarnersModel({
    required String period,
    @Default(<PlayerEarnerRowModel>[]) List<PlayerEarnerRowModel> rows,
  }) = _PlayersTopEarnersModel;

  factory PlayersTopEarnersModel.fromJson(Map<String, dynamic> json) =>
      _$PlayersTopEarnersModelFromJson(json);
}

/// Wire model for one rail row — mirrors the backend `PlayerEarnerRowDto`.
@Freezed(copyWith: false, equal: false)
abstract class PlayerEarnerRowModel with _$PlayerEarnerRowModel {
  const factory PlayerEarnerRowModel({
    required int rank,
    required int userId,
    required String nickname,
    String? avatarUrl,
    String? country,
    String? title,
    @Default(0) int games,
    @Default(0) int wins,
    @Default(0) double earned,
    @Default(0) double delta,
  }) = _PlayerEarnerRowModel;

  factory PlayerEarnerRowModel.fromJson(Map<String, dynamic> json) =>
      _$PlayerEarnerRowModelFromJson(json);
}
