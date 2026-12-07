import 'package:playchess2earn/src/features/matchmaking/domain/entities/bot_game_terms.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/errors/bot_game_exception.dart';

abstract interface class BotGameRepository {
  /// Starts a game against the computer on [terms] and completes with its id.
  ///
  /// Throws a [BotGameActiveException] when one is already running, and a
  /// [BotVariantUnsupportedException] for a variant the computer does not
  /// play; anything else as it came.
  Future<String> start(BotGameTerms terms);
}
