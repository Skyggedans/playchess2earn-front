import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/game/domain/entities/spectator.dart';

part 'game_audience.freezed.dart';

/// Everyone watching a board: how many, and which of them have names.
///
/// The two numbers are deliberately different. [spectators] can only ever hold
/// accounts — a row needs a nickname, a rating and an avatar to exist — while
/// [viewers] counts subscriptions and so includes the guests that watching
/// without an account produces. Showing only the first is how a board with an
/// audience reads as empty.
@Freezed(toJson: false, fromJson: false)
abstract class GameAudience with _$GameAudience {
  const factory GameAudience({
    @Default(0) int viewers,
    @Default(IListConst([])) IList<Spectator> spectators,
  }) = _GameAudience;
}
