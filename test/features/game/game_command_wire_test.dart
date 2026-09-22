// What each board command is on the wire. The server reads `{a, i}` — an
// action and an interaction — off `/app/game/{id}/interaction` and nothing
// else; a factory that named the wrong pair would be refused with a code the
// player cannot act on, or would do something other than what they pressed.
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/game/data/datasources/game_command_realtime_datasource.dart';
import 'package:playchess2earn/src/features/game/data/datasources/game_remote_datasource.dart';
import 'package:playchess2earn/src/features/game/data/models/game.dart';
import 'package:playchess2earn/src/features/game/data/repositories/game_command_repository_impl.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_command_repository.dart';

class _RecordingRealtime extends Fake implements GameCommandRealtimeDataSource {
  final sent = <(String, StompGameInteractionModel)>[];

  @override
  void sendInteraction({
    required String destination,
    required StompGameInteractionModel interaction,
  }) => sent.add((destination, interaction));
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

  group('every other command names its pair', () {
    for (final (name, send, wire) in _others) {
      test(name, () {
        send(repository);

        expect(sent(), wire);
      });
    }
  });
}
