import 'package:playchess2earn/src/core/network/converters.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';

extension CreateGameStake on Game {
  /// The whole-USDT stake currently held in the draft.
  int get betAmount => moneyToDouble(bet).round();
}
