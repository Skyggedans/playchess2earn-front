// What each board command is on the wire. The server reads `{a, i}` — an
// action and an interaction — off `/app/game/{id}/interaction`, with the
// round the command was sent in (`rn`) and, on an answer, the offer it
// answers (`oid`); a factory that named the wrong pair would be refused with
// a code the player cannot act on, or would do something other than what they
// pressed. A move and a drop go to `/app/game/{id}/move`, and a drop is told
// from a move by its UCI alone.
//
// The tests named `GR-…:` here pin rules of docs/game-rules.md — the
// game-rules contract. `flutter test --tags game-rules` runs the tagged files
// alone; a contract test may be extended, never deleted or weakened without
// the document changing in the same commit.
@Tags(['game-rules'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/game/data/datasources/game_command_realtime_datasource.dart';
import 'package:playchess2earn/src/features/game/data/datasources/game_remote_datasource.dart';
import 'package:playchess2earn/src/features/game/data/models/game.dart';
import 'package:playchess2earn/src/features/game/data/repositories/game_command_repository_impl.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_command_repository.dart';

class _RecordingRealtime extends Fake implements GameCommandRealtimeDataSource {
  final sent = <(String, StompGameInteractionModel)>[];
  final moves = <(String, StompMoveModel)>[];

  @override
  void sendInteraction({
    required String destination,
    required StompGameInteractionModel interaction,
  }) => sent.add((destination, interaction));

  @override
  void sendMove({required String destination, required StompMoveModel move}) =>
      moves.add((destination, move));
}

class _NoRemote extends Fake implements GameRemoteDataSource {}

/// A command by what it does on the repository, and the `(a, i)` it must be.
typedef _Case = (
  String name,
  void Function(GameCommandRepository repository) send,
  (String, String) wire,
);

const _takebacks = <_Case>[
  ('asked for', _offerRevertMove, ('OFFER', 'REVERT_MOVE')),
  ('granted', _acceptRevertMove, ('CONFIRM', 'REVERT_MOVE')),
  ('declined', _declineRevertMove, ('CANCEL', 'REVERT_MOVE')),
];

const _others = <_Case>[
  ('a draw offer', _offerDraw, ('OFFER', 'DRAW')),
  ('a draw accepted', _acceptDraw, ('CONFIRM', 'DRAW')),
  ('a draw declined', _declineDraw, ('CANCEL', 'DRAW')),
  ('a resignation', _resign, ('OFFER', 'RESIGN')),
  ('an abort', _abort, ('CONFIRM', 'CANCEL_GAME')),
  ('a rematch offer', _offerRematch, ('OFFER', 'REMATCH')),
  ('a rematch accepted', _acceptRematch, ('CONFIRM', 'REMATCH')),
  ('a rematch declined', _declineRematch, ('CANCEL', 'REMATCH')),
  ('a gift of time', _addTime, ('OFFER', 'ADD_TIME')),
];

void _offerRevertMove(GameCommandRepository r) => r.offerRevertMove();
void _acceptRevertMove(GameCommandRepository r) => r.acceptRevertMove();
void _declineRevertMove(GameCommandRepository r) => r.declineRevertMove();
void _offerDraw(GameCommandRepository r) => r.offerDraw();
void _acceptDraw(GameCommandRepository r) => r.acceptDraw();
void _declineDraw(GameCommandRepository r) => r.declineDraw();
void _resign(GameCommandRepository r) => r.resign();
void _abort(GameCommandRepository r) => r.abort();
void _offerRematch(GameCommandRepository r) => r.offerRematch();
void _acceptRematch(GameCommandRepository r) => r.acceptRematch();
void _declineRematch(GameCommandRepository r) => r.declineRematch();
void _addTime(GameCommandRepository r) => r.addTime();

void main() {
  late _RecordingRealtime realtime;
  late GameCommandRepository repository;

  setUp(() {
    realtime = _RecordingRealtime();
    repository = GameCommandRepositoryImpl(
      realtimeDataSource: realtime,
      remoteDataSource: _NoRemote(),
      gameId: 'g1',
    );
  });

  /// The one frame sent, as `(a, i)`, having gone to this game's interaction
  /// destination.
  (String, String) sent() {
    final (destination, interaction) = realtime.sent.single;
    final json = interaction.toJson();

    expect(destination, '/app/game/g1/interaction');

    return (json['a'] as String, json['i'] as String);
  }

  group('a takeback travels as REVERT_MOVE', () {
    for (final (name, send, wire) in _takebacks) {
      test(name, () {
        send(repository);

        expect(sent(), wire);
      });
    }
  });

  group('the move channel', () {
    /// The one move sent, as the JSON that goes out, having gone to this
    /// game's move destination.
    Map<String, dynamic> moveSent() {
      final (destination, move) = realtime.moves.single;

      expect(destination, '/app/game/g1/move');

      return move.toJson();
    }

    test('GR-DROP-03: a drop goes out the way scalachess writes it', () {
      repository.drop(.knight, 'f3', number: 7);

      final json = moveSent();

      expect(json['u'], 'N@f3');
      expect(json['t'], 'f3');
      expect(json['f'], isNull);
      expect(json['d'], isTrue);
      expect(json['n'], 7);
    });

    test('a move made by dragging a piece is no drop', () {
      // The board reports whether a move was dragged; the flag rode on the
      // wire as `d` and said "drop" for every dragged move.
      repository.move('e2', 'e4', 'e2e4', number: 1);

      final json = moveSent();

      expect(json['u'], 'e2e4');
      expect(json['f'], 'e2');
      expect(json['d'], isNot(true));
    });

    test('a move names its round as rn', () {
      repository.move('e2', 'e4', 'e2e4', number: 1, round: 2);

      expect(moveSent()['rn'], 2);
    });

    test('a drop names its round as rn', () {
      repository.drop(.knight, 'f3', number: 7, round: 2);

      expect(moveSent()['rn'], 2);
    });

    test('a move with no round to name sends no rn', () {
      repository.move('e2', 'e4', 'e2e4', number: 1);

      expect(moveSent().containsKey('rn'), isFalse);
    });
  });

  group('what a command names', () {
    /// The one interaction sent, as the JSON that goes out.
    Map<String, dynamic> interactionSent() => realtime.sent.single.$2.toJson();

    test('an answer names the offer as oid and the round as rn', () {
      repository.declineRematch(offerId: 'o-1', round: 2);

      expect(interactionSent(), {
        'a': 'CANCEL',
        'i': 'REMATCH',
        'oid': 'o-1',
        'rn': 2,
      });
    });

    test('a command that answers no offer names only its round', () {
      repository.resign(round: 2);

      expect(interactionSent(), {'a': 'OFFER', 'i': 'RESIGN', 'rn': 2});
    });

    test('a command with nothing to name goes out as an action and a kind', () {
      // No frame yet, or a board with no offer standing: the keys are left
      // out rather than sent as null.
      repository.acceptDraw();

      expect(interactionSent(), {'a': 'CONFIRM', 'i': 'DRAW'});
    });
  });

  group('every other command names its pair', () {
    for (final (name, send, wire) in _others) {
      test(name, () {
        send(repository);

        expect(sent(), wire);
      });
    }
  });
}
