import 'package:flutter_test/flutter_test.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/video_block.dart';

GameState _game({
  GameStatus status = GameStatus.inProgress,
  bool isRecordable = true,
}) => GameState(
  id: 'g1',
  receivedAt: DateTime.now(),
  timersUpdatedAt: DateTime.now(),
  ownSide: .white,
  currentSide: .white,
  whitePlayerTime: const Duration(minutes: 5),
  blackPlayerTime: const Duration(minutes: 5),
  status: status,
  isSpectator: false,
  lobbyGame: Game.defaults().copyWith(
    timeLimit: .limited,
    recordable: isRecordable,
    bet: Money.fromNum(10, isoCode: 'USDT'),
  ),
);

void main() {
  // "May I join the room?" and "is egress running?" used to be one boolean fed
  // to both the connect gate and the red REC lead. They are not the same
  // question, and on a platform whose fair-play story is the camera, claiming
  // a recording that is not happening is not a cosmetic slip.
  group('isBeingRecorded', () {
    test('a live recordable game is being recorded', () {
      expect(isBeingRecorded(_game()), isTrue);
    });

    test('a table that has not started is not', () {
      expect(isBeingRecorded(_game(status: .waitingForOpponent)), isFalse);
    });

    test('a live game the table opted out of recording is not', () {
      expect(isBeingRecorded(_game(isRecordable: false)), isFalse);
    });

    test('a finished game is not', () {
      expect(isBeingRecorded(_game(status: .finished)), isFalse);
    });
  });

  group('canJoinRecordingRoom', () {
    test('a live game is joinable', () {
      expect(canJoinRecordingRoom(GameStatus.inProgress), isTrue);
      expect(canJoinRecordingRoom(GameStatus.started), isTrue);
    });

    test('a table that has not started is not joinable', () {
      expect(canJoinRecordingRoom(GameStatus.waitingForOpponent), isFalse);
    });

    test('terminal games are not joinable', () {
      for (final status in const [
        GameStatus.aborted,
        GameStatus.drawn,
        GameStatus.finished,
        GameStatus.forfeited,
        GameStatus.resigned,
        GameStatus.timedOut,
      ]) {
        expect(canJoinRecordingRoom(status), isFalse, reason: '$status');
      }
    });

    test('an unknown status is not joinable', () {
      expect(canJoinRecordingRoom(null), isFalse);
    });
  });
}
