import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart';

part 'watch_highlights.freezed.dart';
part 'watch_highlights.g.dart';

@Freezed(copyWith: false, equal: false)
abstract class WatchHighlightsModel with _$WatchHighlightsModel {
  const factory WatchHighlightsModel({
    @Default(<WatchPoolRowModel>[]) List<WatchPoolRowModel> topPools,
    @Default(<WatchEarnerRowModel>[]) List<WatchEarnerRowModel> topEarners,
  }) = _WatchHighlightsModel;

  factory WatchHighlightsModel.fromJson(Map<String, dynamic> json) =>
      _$WatchHighlightsModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class WatchPoolRowModel with _$WatchPoolRowModel {
  const factory WatchPoolRowModel({
    required int rank,
    required String gameId,
    required GameModelVariant variant,
    required double pool,
    required bool live,
    String? whiteNickname,
    String? blackNickname,
    @Default(false) bool whiteIsBot,
    @Default(false) bool blackIsBot,
  }) = _WatchPoolRowModel;

  factory WatchPoolRowModel.fromJson(Map<String, dynamic> json) =>
      _$WatchPoolRowModelFromJson(json);
}

@Freezed(copyWith: false, equal: false)
abstract class WatchEarnerRowModel with _$WatchEarnerRowModel {
  const factory WatchEarnerRowModel({
    required int rank,
    required int userId,
    required String nickname,
    required int games,
    required int wins,
    required double profit,
    String? avatarUrl,
  }) = _WatchEarnerRowModel;

  factory WatchEarnerRowModel.fromJson(Map<String, dynamic> json) =>
      _$WatchEarnerRowModelFromJson(json);
}
