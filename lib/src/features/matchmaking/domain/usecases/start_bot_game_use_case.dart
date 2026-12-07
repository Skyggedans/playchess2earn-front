import 'package:playchess2earn/src/features/matchmaking/domain/entities/bot_game_terms.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/repositories/bot_game_repository.dart';

class StartBotGameUseCase {
  const StartBotGameUseCase({required this._repository});

  final BotGameRepository _repository;

  Future<String> call(BotGameTerms terms) => _repository.start(terms);
}
