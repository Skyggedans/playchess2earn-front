import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/core/network/converters.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/matchmaking/data/mappers/matchmaking_mapper.dart';
import 'package:playchess2earn/src/features/matchmaking/data/models/bot_game.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/bot_game_terms.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/enums/bot_level.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/game_model.dart'
    show GameModelSideSelection, GameModelTimeLimit, GameModelVariant;
import 'package:playchess2earn/src/features/shared/data/mappers/game_enum_converters.dart';

import 'bot_game_mapper.auto_mappr.dart';

/// Domain → wire for a game against the computer (EG-883), through the same
/// converters the matchmaking search uses, so the two requests can never
/// spell a term differently.
@AutoMappr([
  MapType<BotGameTerms, BotGameRequest>(),
], converters: _botGameConverters)
class BotGameMapper extends $BotGameMapper {
  const BotGameMapper();
}

const _botGameConverters = [
  ...coreConverters,
  TypeConverter<GameVariant, GameModelVariant>(gameVariantToGameModelMode),
  TypeConverter<GameTimeLimit, GameModelTimeLimit>(
    gameTimeLimitToMatchmakingTimeLimit,
  ),
  TypeConverter<GameSideSelection, GameModelSideSelection>(
    gameSideToMatchmakingSide,
  ),
  TypeConverter<BotLevel, BotGameModelLevel>(encodeBotLevel),
];

BotGameModelLevel encodeBotLevel(BotLevel source) => switch (source) {
  .easy => .EASY,
  .medium => .MEDIUM,
  .hard => .HARD,
};

BotGameRequest botGameTermsToRequest(BotGameTerms source) =>
    const BotGameMapper().convert<BotGameTerms, BotGameRequest>(source);
