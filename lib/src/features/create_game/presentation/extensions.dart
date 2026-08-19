import 'package:playchess2earn/src/core/network/converters.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

extension CreateGameStake on Game {
  /// The whole-USDT stake currently held in the draft.
  int get betAmount => moneyToDouble(bet).round();

  /// The draft's `base+increment` time control, or `∞` when unlimited.
  String get timeControlLabel {
    if (timeLimit == GameTimeLimit.unlimited) {
      return '∞';
    }

    return '${time.inMinutes}+${timeIncrement.inSeconds}';
  }
}
