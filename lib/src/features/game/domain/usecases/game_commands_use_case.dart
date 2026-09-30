import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_command_repository.dart';

class GameCommandsUseCase {
  const GameCommandsUseCase({required this._gameCommandRepository});

  final GameCommandRepository _gameCommandRepository;

  void abort() => _gameCommandRepository.abort();

  Future<void> claimForfeit() => _gameCommandRepository.claimForfeit();

  void acceptDraw() => _gameCommandRepository.acceptDraw();

  void acceptRematch() => _gameCommandRepository.acceptRematch();

  void acceptRevertMove() => _gameCommandRepository.acceptRevertMove();

  void declineDraw() => _gameCommandRepository.declineDraw();

  void declineRematch() => _gameCommandRepository.declineRematch();

  void declineRevertMove() => _gameCommandRepository.declineRevertMove();

  void move(
    String from,
    String to,
    String uci, {
    Piece? promotion,
    int? number,
  }) => _gameCommandRepository.move(
    from,
    to,
    uci,
    promotion: promotion,
    number: number,
  );

  void drop(PieceRole role, String square, {int? number}) =>
      _gameCommandRepository.drop(role, square, number: number);

  void offerDraw() => _gameCommandRepository.offerDraw();

  void offerRematch() => _gameCommandRepository.offerRematch();

  void offerRevertMove() => _gameCommandRepository.offerRevertMove();

  void resign() => _gameCommandRepository.resign();

  void addTime() => _gameCommandRepository.addTime();

  void sendMove(Move move) => _gameCommandRepository.sendMove(move);
}
