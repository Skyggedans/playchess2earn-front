import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/matchmaking/data/api/bot_game_api.dart';
import 'package:playchess2earn/src/features/matchmaking/data/datasources/bot_game_remote_datasource.dart';
import 'package:playchess2earn/src/features/matchmaking/data/mappers/matchmaking_mapper.dart';
import 'package:playchess2earn/src/features/matchmaking/data/models/bot_game.dart';
import 'package:playchess2earn/src/features/matchmaking/data/repositories/bot_game_repository_impl.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/bot_game_terms.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/enums/bot_level.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/errors/bot_game_exception.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/usecases/start_bot_game_use_case.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';

/// `POST /bot-games` (EG-883): a free game against the computer on the terms
/// the search that found nobody ran on — the same field names, types and
/// units the matchmaking search sends — plus the level picked.
void main() {
  final criteria = MatchmakingCriteria(
    bet: Money.fromNum(0, isoCode: 'USDT'),
    variant: .classic,
    timeLimit: .limited,
    side: .white,
    time: const Duration(minutes: 5),
    timeIncrement: const Duration(seconds: 3),
    recordable: false,
  );

  group('which searches may offer the computer', () {
    test('a free classic or antichess search may', () {
      expect(criteria.isComputerPlayable, isTrue);
      expect(criteria.copyWith(variant: .antiChess).isComputerPlayable, isTrue);
    });

    test('a staked search may not', () {
      expect(
        criteria
            .copyWith(bet: Money.fromNum(5, isoCode: 'USDT'))
            .isComputerPlayable,
        isFalse,
      );
    });

    test('no other variant may', () {
      final others = GameVariant.values.where(
        (variant) => variant != .classic && variant != .antiChess,
      );

      for (final variant in others) {
        expect(
          criteria.copyWith(variant: variant).isComputerPlayable,
          isFalse,
          reason: '$variant',
        );
      }
    });
  });

  group('the levels', () {
    test('are Easy, Medium and Hard at about 1000, 1500 and 2000', () {
      expect(BotLevel.values, [BotLevel.easy, BotLevel.medium, BotLevel.hard]);
      expect(BotLevel.values.map((level) => level.rating), [1000, 1500, 2000]);
    });
  });

  group('the request', () {
    test(
      'carries the search terms as the search request does, and the level',
      () async {
        final api = _Api();

        final gameId = await _repository(
          api,
        ).start(criteria.botGameTerms(.medium));

        expect(gameId, 'g42');
        expect(api.requests.single.toJson(), {
          'variant': 'CLASSIC',
          'timeLimit': 'LIMITED',
          'time': 300000,
          'timeIncrement': 3000,
          'side': 'WHITE',
          'level': 'MEDIUM',
        });
      },
    );

    test('names every term exactly as the matchmaking search does', () async {
      final api = _Api();

      await _repository(api).start(
        criteria
            .copyWith(variant: .antiChess, side: .random)
            .botGameTerms(.hard),
      );

      final search = gameToMatchmakingSearchRequest(
        Game.defaults().copyWith(
          variant: .antiChess,
          side: .random,
          timeLimit: .limited,
          time: const Duration(minutes: 5),
          timeIncrement: const Duration(seconds: 3),
        ),
      ).toJson();

      final request = api.requests.single.toJson();

      for (final key in ['variant', 'timeLimit', 'time', 'timeIncrement']) {
        expect(request[key], search[key], reason: key);
      }

      expect(request['side'], search['side']);
      expect(request['level'], 'HARD');
    });

    test('each level travels by its wire name', () async {
      final api = _Api();
      final repository = _repository(api);

      for (final level in BotLevel.values) {
        await repository.start(criteria.botGameTerms(level));
      }

      expect(api.requests.map((request) => request.toJson()['level']), [
        'EASY',
        'MEDIUM',
        'HARD',
      ]);
    });

    test('the response reads the new game id', () {
      expect(BotGameModel.fromJson(const {'gameId': 'g9'}).gameId, 'g9');
    });
  });

  group('a refusal', () {
    test('an active bot game with an id names the game to open', () async {
      final api = _Api(
        failure: _refusal(409, {'error': 'BOT_GAME_ACTIVE', 'gameId': 'g7'}),
      );

      await expectLater(
        _repository(api).start(criteria.botGameTerms(.easy)),
        throwsA(
          isA<BotGameActiveException>().having(
            (error) => error.gameId,
            'gameId',
            'g7',
          ),
        ),
      );
    });

    test('an active bot game without an id says so with no game', () async {
      final api = _Api(failure: _refusal(409, {'error': 'BOT_GAME_ACTIVE'}));

      await expectLater(
        _repository(api).start(criteria.botGameTerms(.easy)),
        throwsA(
          isA<BotGameActiveException>().having(
            (error) => error.gameId,
            'gameId',
            isNull,
          ),
        ),
      );
    });

    test('a variant the computer does not play is its own refusal', () async {
      final api = _Api(
        failure: _refusal(400, {'error': 'BOT_VARIANT_UNSUPPORTED'}),
      );

      await expectLater(
        _repository(api).start(criteria.botGameTerms(.easy)),
        throwsA(isA<BotVariantUnsupportedException>()),
      );
    });

    test('anything else is passed on as it came', () async {
      final api = _Api(failure: _refusal(500, {'error': 'INTERNAL'}));

      await expectLater(
        _repository(api).start(criteria.botGameTerms(.easy)),
        throwsA(isA<DioException>()),
      );
    });
  });

  test('the use case starts the game on the repository', () async {
    final api = _Api();

    final gameId = await StartBotGameUseCase(
      repository: _repository(api),
    ).call(criteria.botGameTerms(.easy));

    expect(gameId, 'g42');
    expect(api.requests, hasLength(1));
  });
}

BotGameRepositoryImpl _repository(BotGameApi api) =>
    BotGameRepositoryImpl(remoteDataSource: BotGameRemoteDataSource(api));

DioException _refusal(int status, Map<String, dynamic> body) {
  final options = RequestOptions(path: '/bot-games');

  return DioException(
    requestOptions: options,
    type: .badResponse,
    response: Response<dynamic>(
      requestOptions: options,
      statusCode: status,
      data: body,
    ),
  );
}

/// Answers every start with `g42`, or with [_failure] every time.
class _Api implements BotGameApi {
  _Api({this._failure});

  final DioException? _failure;

  final List<BotGameRequest> requests = [];

  @override
  Future<BotGameModel> start({
    required BotGameRequest request,
    CancelToken? cancelToken,
  }) async {
    requests.add(request);

    if (_failure case final failure?) throw failure;

    return const BotGameModel(gameId: 'g42');
  }
}
