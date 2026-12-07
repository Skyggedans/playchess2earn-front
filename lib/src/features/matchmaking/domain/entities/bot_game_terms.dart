import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/enums/bot_level.dart';

part 'bot_game_terms.freezed.dart';

/// The variants the computer plays (EG-883).
const botVariants = {GameVariant.classic, GameVariant.antiChess};

/// A game against the computer: the time control and side of the search that
/// found nobody, and the level picked. Never a stake — the computer plays
/// free games only.
@Freezed(fromJson: false, toJson: false)
abstract class BotGameTerms with _$BotGameTerms {
  const factory BotGameTerms({
    required GameVariant variant,
    required GameTimeLimit timeLimit,
    required GameSideSelection side,
    required Duration time,
    required Duration timeIncrement,
    required BotLevel level,
  }) = _BotGameTerms;
}

extension MatchmakingCriteriaComputer on MatchmakingCriteria {
  /// Whether a search on these terms may be offered the computer once it has
  /// found nobody: only a free one, and only in a variant the computer plays.
  bool get isComputerPlayable => bet.isZero && botVariants.contains(variant);

  /// These terms as a game against the computer at [level].
  BotGameTerms botGameTerms(BotLevel level) => BotGameTerms(
    variant: variant,
    timeLimit: timeLimit,
    side: side,
    time: time,
    timeIncrement: timeIncrement,
    level: level,
  );
}
