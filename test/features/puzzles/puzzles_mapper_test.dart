import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/puzzles/data/mappers/puzzles_mapper.dart';
import 'package:playchess2earn/src/features/puzzles/data/models/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_format.dart';

void main() {
  test('a serve maps its epoch stamp into a DateTime', () {
    const model = PuzzleServeModel(
      ordinal: 0,
      fen: '6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1',
      sideToMove: 'white',
      rating: 1240,
      moveCount: 1,
      ply: 0,
      servedAt: 1735689600000,
      theme: 'backRank',
    );

    final entity = puzzleServeModelToEntity(model);

    expect(entity.servedAt, DateTime.fromMillisecondsSinceEpoch(1735689600000));
    expect(entity.theme, 'backRank');
  });

  test('a serve with no theme is a staked puzzle still being solved', () {
    // The server withholds the theme while a staked puzzle is unsolved —
    // "back rank" names the move.
    const model = PuzzleServeModel(
      ordinal: 0,
      fen: '6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1',
      sideToMove: 'white',
      rating: 1240,
      moveCount: 1,
      ply: 0,
      servedAt: 1735689600000,
    );

    expect(puzzleServeModelToEntity(model).theme, isNull);
  });

  test('a mode this build does not know decodes without throwing', () {
    // The server can offer a mode a shipped client predates; hiding a card is
    // survivable, throwing on the whole hub is not.
    final model = PuzzleModeInfoModel.fromJson(const {
      'key': 'BLITZ_LADDER',
      'seats': 4,
      'stakes': <double>[5],
      'rakeBps': 800,
      'available': true,
    });

    expect(model.key, PuzzleModelMode.UNKNOWN);
    expect(puzzleModesToEntities([model]).single.key, PuzzleMode.unknown);
  });

  test('a mode the server has not flagged is not popular', () {
    // The flag is newer than the DTO; a server that predates it sends no key,
    // and the card must not light a badge on a field that was never there.
    final model = PuzzleModeInfoModel.fromJson(const {
      'key': 'DUEL',
      'seats': 2,
      'stakes': <double>[5, 10],
      'rakeBps': 1000,
      'available': true,
    });

    expect(puzzleModesToEntities([model]).single.isPopular, isFalse);
  });

  test('a mode the server flags popular carries the flag across', () {
    final model = PuzzleModeInfoModel.fromJson(const {
      'key': 'DUEL',
      'seats': 2,
      'stakes': <double>[5, 10],
      'rakeBps': 1000,
      'available': true,
      'popular': true,
    });

    expect(puzzleModesToEntities([model]).single.isPopular, isTrue);
  });

  test('a session maps its clock into absolute times', () {
    final model = PuzzleSessionModel.fromJson(const {
      'id': 'abc123',
      'mode': 'RUSH',
      'status': 'RUNNING',
      'stake': 10.0,
      'pot': 24.0,
      'seats': 1,
      'serverNow': 1735689600000,
      'deadlineAt': 1735689780000,
      'players': <Map<String, dynamic>>[],
    });

    final entity = puzzleSessionModelToEntity(model);

    expect(entity.mode, PuzzleMode.rush);
    expect(entity.status, PuzzleSessionStatus.running);
    // The clock is measured against the server's own now, not the device's — a
    // wrong device clock must not change the game.
    expect(entity.remaining, const Duration(minutes: 3));
  });

  test('a session with no deadline has no clock at all', () {
    final model = PuzzleSessionModel.fromJson(const {
      'id': 'abc123',
      'mode': 'FREE',
      'status': 'RUNNING',
      'stake': 0.0,
      'pot': 0.0,
      'seats': 1,
      'serverNow': 1735689600000,
      'players': <Map<String, dynamic>>[],
    });

    expect(puzzleSessionModelToEntity(model).remaining, isNull);
  });

  test('an expired deadline clamps to zero rather than going negative', () {
    final model = PuzzleSessionModel.fromJson(const {
      'id': 'abc123',
      'mode': 'RUSH',
      'status': 'RUNNING',
      'stake': 10.0,
      'pot': 24.0,
      'seats': 1,
      'serverNow': 1735689780000,
      'deadlineAt': 1735689600000,
      'players': <Map<String, dynamic>>[],
    });

    expect(puzzleSessionModelToEntity(model).remaining, Duration.zero);
  });

  test('an open seat carries the table, its opener and when it opened', () {
    // The B3 contract: one card per table, with the player waiting at it and
    // an epoch stamp the ⏳ wait is measured from. `openTables` is a key kept
    // on the wire one release for older bundles; this one must not trip on it.
    final model = PuzzleHubModel.fromJson(
      _hubJson(
        serverNow: 1735689645500,
        openSeats: const [
          {
            'tableId': 'tbl-7',
            'mode': 'DUEL',
            'stake': 5.0,
            'pot': 10.0,
            'seats': 2,
            'seatsTaken': 1,
            'openedAt': 1735689600000,
            'player': {
              'nickname': 'lazymeercat616',
              'avatarUrl': 'https://cdn.example/a.png',
              'title': 'IM',
              'rating': 1512,
            },
            'openTables': 3,
          },
        ],
      ),
    );

    final hub = puzzleHubModelToEntity(model);
    final seat = hub.openSeats.single;

    expect(seat.tableId, 'tbl-7');
    expect(seat.mode, PuzzleMode.duel);
    expect(seat.seatsTaken, 1);
    expect(seat.openedAt, DateTime.fromMillisecondsSinceEpoch(1735689600000));
    expect(seat.player.nickname, 'lazymeercat616');
    expect(seat.player.avatarUrl, 'https://cdn.example/a.png');
    expect(seat.player.title, 'IM');
    expect(seat.player.rating, 1512);
    expect(hub.serverNow, DateTime.fromMillisecondsSinceEpoch(1735689645500));
  });

  test('a seat whose player has no title or avatar still decodes', () {
    final model = PuzzleHubModel.fromJson(
      _hubJson(
        serverNow: 1735689645500,
        openSeats: const [
          {
            'tableId': 'tbl-8',
            'mode': 'RACE',
            'stake': 10.0,
            'pot': 30.0,
            'seats': 6,
            'seatsTaken': 3,
            'openedAt': 1735689600000,
            'player': {'nickname': 'angryswan732', 'rating': 1440},
          },
        ],
      ),
    );

    final player = puzzleHubModelToEntity(model).openSeats.single.player;

    expect(player.title, isNull);
    expect(player.avatarUrl, isNull);
    expect(player.rating, 1440);
  });

  test('a hub from a server that predates serverNow has no clock', () {
    // Older backends send neither `serverNow` nor per-table seats; the hub
    // must still open, with nothing to measure a wait against.
    final hub = puzzleHubModelToEntity(PuzzleHubModel.fromJson(_hubJson()));

    expect(hub.serverNow, isNull);
    expect(hub.openSeats, isEmpty);
  });

  test('a move result renames the wire booleans to read as verdicts', () {
    final model = PuzzleMoveResultModel.fromJson(const {
      'correct': true,
      'solved': false,
      'result': 'PENDING',
      'points': 0,
      'score': 3,
      'solvedCount': 1,
      'misses': 0,
      'combo': 2,
      'replyUci': 'f8d8',
      'fen': '3r2k1/5ppp/8/8/8/8/8/4R1K1 w - - 0 2',
    });

    final entity = puzzleMoveResultModelToEntity(model);

    expect(entity.isCorrect, isTrue);
    expect(entity.isSolved, isFalse);
    expect(entity.replyUci, 'f8d8');
  });

  test('amounts drop empty cents, group thousands and carry no sign', () {
    // The sign belongs to the widget that draws the figure (see
    // signed_coin_amount_test.dart); the formatter hands back digits only.
    expect(puzzleAmount(184), '184');
    expect(puzzleAmount(12640), '12,640');
    expect(puzzleAmount(19.5), '19.50');
    expect(puzzleAmount(-10), '10');
  });

  test('counts are grouped by thousands, like the mockup’s toLocaleString', () {
    expect(puzzleCount(0), '0');
    expect(puzzleCount(999), '999');
    expect(puzzleCount(1000), '1,000');
    expect(puzzleCount(4127), '4,127');
    expect(puzzleCount(1234567), '1,234,567');
  });

  test('a REFUNDED player row decodes into the refunded outcome', () {
    // The backend's `PuzzlePlayerOutcome.REFUNDED`: the session never started,
    // or a duel nobody solved — the stake went back either way.
    final model = PuzzlePlayerModel.fromJson(const {
      'nickname': 'winged004',
      'score': 0,
      'solved': 0,
      'misses': 0,
      'combo': 0,
      'outcome': 'REFUNDED',
      'payout': 10,
      'isYou': true,
    });

    expect(model.outcome, PuzzlePlayerModelOutcome.REFUNDED);
    expect(
      decodePuzzlePlayerOutcome(model.outcome),
      PuzzlePlayerOutcome.refunded,
    );
  });

  group('a player who finished a tournament early', () {
    Map<String, dynamic> row(String nickname, {bool? finished}) => {
      'nickname': nickname,
      'score': 30,
      'solved': 3,
      'misses': 0,
      'combo': 0,
      'outcome': 'PENDING',
      'payout': 0,
      'isYou': nickname == 'you',
      'finished': ?finished,
    };

    PuzzleSession session(List<Map<String, dynamic>> players) =>
        puzzleSessionModelToEntity(
          PuzzleSessionModel.fromJson({
            'id': 't1',
            'mode': 'TOURNAMENT',
            'status': 'RUNNING',
            'stake': 5.0,
            'pot': 15.0,
            'seats': 3,
            'serverNow': 1735689600000,
            'players': players,
          }),
        );

    test('is read off the REST session as finished', () {
      final entity = session([
        row('you', finished: true),
        row('rival', finished: false),
      ]);

      expect(entity.you?.isFinished, isTrue);
      expect(entity.players.last.isFinished, isFalse);
    });

    test('is not finished when an older server names no flag', () {
      expect(session([row('you')]).you?.isFinished, isFalse);
    });

    test('is folded in from the scoreboard broadcast', () {
      final current = session([row('you'), row('rival')]);
      final update = PuzzleSessionStompModel.fromJson(const {
        'id': 't1',
        'mode': 'TOURNAMENT',
        'status': 'RUNNING',
        'seats': 3,
        'seatsTaken': 2,
        'serverNow': 1735689601000,
        'players': [
          {
            'nickname': 'you',
            'score': 30,
            'solved': 3,
            'misses': 0,
            'isDone': true,
            'finished': true,
          },
          {
            'nickname': 'rival',
            'score': 40,
            'solved': 4,
            'misses': 0,
            'isDone': false,
            'finished': false,
          },
        ],
      });

      final live = puzzleStompModelToSession(update, current);

      expect(live.you?.isFinished, isTrue);
      expect(live.players.last.isFinished, isFalse);
    });

    test('keeps what the REST session said when a frame has no flag', () {
      final current = session([row('you', finished: true)]);
      final update = PuzzleSessionStompModel.fromJson(const {
        'id': 't1',
        'mode': 'TOURNAMENT',
        'status': 'RUNNING',
        'seats': 3,
        'seatsTaken': 1,
        'serverNow': 1735689601000,
        'players': [
          {
            'nickname': 'you',
            'score': 30,
            'solved': 3,
            'misses': 0,
            'isDone': true,
          },
        ],
      });

      expect(
        puzzleStompModelToSession(update, current).you?.isFinished,
        isTrue,
      );
    });
  });

  group('a move request (EG-821)', () {
    Map<String, dynamic> wire(PuzzleMoveRequestModel model) =>
        jsonDecode(jsonEncode(model.toJson())) as Map<String, dynamic>;

    test('carries the telemetry under the names the server reads', () {
      const telemetry = PuzzleMoveTelemetry(
        blurCount: 2,
        hiddenMs: 1750,
        pointerEvents: 14,
        hasHoveredBeforeMove: true,
        inputKind: .drag,
        isWebdriver: false,
        platform: .web,
      );

      final body = wire(
        PuzzleMoveRequestModel(
          ordinal: 0,
          ply: 2,
          uci: 'a1a8',
          clientElapsedMs: 4100,
          telemetry: puzzleMoveTelemetryToModel(telemetry),
        ),
      );

      expect(body['telemetry'], {
        'blurCount': 2,
        'hiddenMs': 1750,
        'pointerEvents': 14,
        'hoveredBeforeMove': true,
        'inputKind': 'drag',
        'webdriver': false,
        'platform': 'web',
      });
    });

    test('spells every input kind and platform the way the server does', () {
      Map<String, dynamic> kind(PuzzleInputKind value) =>
          wire(
                PuzzleMoveRequestModel(
                  ordinal: 0,
                  ply: 0,
                  uci: 'a1a8',
                  telemetry: puzzleMoveTelemetryToModel(
                    PuzzleMoveTelemetry(
                      blurCount: 0,
                      hiddenMs: 0,
                      pointerEvents: 0,
                      hasHoveredBeforeMove: false,
                      inputKind: value,
                      isWebdriver: false,
                      platform: .ios,
                    ),
                  ),
                ),
              )['telemetry']
              as Map<String, dynamic>;

      expect(PuzzleInputKind.values.map((v) => kind(v)['inputKind']), [
        'drag',
        'tap',
        'keyboard',
        'unknown',
      ]);
      expect(kind(.tap)['platform'], 'ios');
    });

    test('a move without telemetry leaves the field out entirely', () {
      // A backend that predates the field would refuse a property it does
      // not know; a free move never has any.
      final body = wire(
        const PuzzleMoveRequestModel(ordinal: 0, ply: 0, uci: 'a1a8'),
      );

      expect(body.containsKey('telemetry'), isFalse);
    });
  });

  group('a payout under fair-play review (EG-824)', () {
    PuzzleSession settled(Map<String, dynamic> you) =>
        puzzleSessionModelToEntity(
          PuzzleSessionModel.fromJson({
            'id': 'd1',
            'mode': 'DUEL',
            'status': 'SETTLED',
            'stake': 5.0,
            'pot': 10.0,
            'seats': 2,
            'serverNow': 1735689600000,
            'players': [
              {
                'nickname': 'you',
                'score': 30,
                'solved': 3,
                'misses': 0,
                'combo': 0,
                'outcome': 'WON',
                'payout': 9.4,
                'isYou': true,
                ...you,
              },
            ],
          }),
        );

    test('reads each state the server names', () {
      expect(
        settled({'payoutStatus': 'NONE'}).you?.payoutStatus,
        PuzzlePayoutStatus.none,
      );
      expect(
        settled({'payoutStatus': 'UNDER_REVIEW'}).you?.payoutStatus,
        PuzzlePayoutStatus.underReview,
      );
      expect(
        settled({'payoutStatus': 'CREDITED'}).you?.payoutStatus,
        PuzzlePayoutStatus.credited,
      );
      expect(
        settled({'payoutStatus': 'REFUSED'}).you?.payoutStatus,
        PuzzlePayoutStatus.refused,
      );
    });

    test('a server that names no state, or one this build predates, reads '
        'as legacy', () {
      expect(settled(const {}).you?.payoutStatus, PuzzlePayoutStatus.legacy);
      expect(
        settled({'payoutStatus': 'ESCROWED_FOREVER'}).you?.payoutStatus,
        PuzzlePayoutStatus.legacy,
      );
    });

    test('a scoreboard broadcast keeps the viewer’s own payout state', () {
      // The broadcast carries no per-viewer payout, so it cannot carry its
      // review state either.
      final current = settled({'payoutStatus': 'UNDER_REVIEW'});
      final update = PuzzleSessionStompModel.fromJson(const {
        'id': 'd1',
        'mode': 'DUEL',
        'status': 'SETTLED',
        'seats': 2,
        'seatsTaken': 2,
        'serverNow': 1735689601000,
        'players': [
          {
            'nickname': 'you',
            'score': 30,
            'solved': 3,
            'misses': 0,
            'isDone': true,
          },
        ],
      });

      expect(
        puzzleStompModelToSession(update, current).you?.payoutStatus,
        PuzzlePayoutStatus.underReview,
      );
    });
  });
}

/// The smallest `GET /puzzles/hub` body that decodes, with the parts under
/// test swapped in.
Map<String, dynamic> _hubJson({
  int? serverNow,
  List<Map<String, dynamic>>? openSeats,
}) => {
  'rating': 1486,
  'dayStreak': 12,
  'earned7d': 184.0,
  'isFreeAvailable': true,
  'modes': <Map<String, dynamic>>[],
  'stats': {
    'rating': 1486,
    'solved': 4127,
    'winRatePercent': 63,
    'dayStreak': 12,
    'bestStreak': 31,
    'netEarned': 642.0,
  },
  'leaderboard': {'top': <Map<String, dynamic>>[]},
  'serverNow': ?serverNow,
  'openSeats': ?openSeats,
};
