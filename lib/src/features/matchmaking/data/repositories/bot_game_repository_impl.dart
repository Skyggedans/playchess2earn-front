import 'package:dio/dio.dart';
import 'package:playchess2earn/src/core/network/api/api_error_code.dart';
import 'package:playchess2earn/src/features/matchmaking/data/datasources/bot_game_remote_datasource.dart';
import 'package:playchess2earn/src/features/matchmaking/data/mappers/bot_game_mapper.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/bot_game_terms.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/errors/bot_game_exception.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/repositories/bot_game_repository.dart';

class BotGameRepositoryImpl implements BotGameRepository {
  BotGameRepositoryImpl({required this._remoteDataSource});

  final BotGameRemoteDataSource _remoteDataSource;

  /// The two refusals the screen has words for become domain errors; any
  /// other failure is passed on as it came, for the screen's general message.
  @override
  Future<String> start(BotGameTerms terms) async {
    try {
      final response = await _remoteDataSource.start(
        botGameTermsToRequest(terms),
      );

      return response.gameId;
    } on DioException catch (error) {
      final code = apiErrorCodeOf(error);
      final status = error.response?.statusCode;

      if (code == 'BOT_GAME_ACTIVE' || status == 409) {
        throw BotGameActiveException(gameId: _gameIdOf(error));
      }

      if (code == 'BOT_VARIANT_UNSUPPORTED') {
        throw const BotVariantUnsupportedException();
      }

      rethrow;
    }
  }

  /// The running game a `BOT_GAME_ACTIVE` refusal names, when it names one.
  static String? _gameIdOf(DioException error) {
    final data = error.response?.data;

    if (data is! Map<String, dynamic>) return null;

    final gameId = data['gameId'];

    return gameId is String && gameId.isNotEmpty ? gameId : null;
  }
}
