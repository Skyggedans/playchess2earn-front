import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/running_games/integration/widgets.dart';
import 'package:playchess2earn/src/features/watch/domain/enums/watch_accent.dart';

part 'watch_tweaks.freezed.dart';

/// How this viewer wants the hub laid out.
///
/// Per device, not per account: the hub is public, and a guest gets to arrange
/// it too. Nothing here changes what is shown — only how much of it fits and
/// what it is picked out in.
@Freezed(toJson: false, fromJson: false)
abstract class WatchTweaks with _$WatchTweaks {
  const factory WatchTweaks({
    @Default(LiveCardDensity.grid) LiveCardDensity density,
    @Default(true) bool hasFeatured,
    @Default(true) bool hasRail,
    @Default(WatchAccent.gold) WatchAccent accent,
  }) = _WatchTweaks;
}
