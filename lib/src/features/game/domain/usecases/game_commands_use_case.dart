import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/enums/piece.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_command_repository.dart';

class GameCommandsUseCase {
  const GameCommandsUseCase({
    required GameCommandRepository gameCommandRepository,
  }) : _repo = gameCommandRepository;

  final GameCommandRepository _repo;

  void abort() => _repo.abort();

  void acceptDraw() => _repo.acceptDraw();

  void acceptRematch() => _repo.acceptRematch();

  void acceptRevertMove() => _repo.acceptRevertMove();

  void declineDraw() => _repo.declineDraw();

  void declineRematch() => _repo.declineRematch();

  void declineRevertMove() => _repo.declineRevertMove();

  void giveUp() => _repo.giveUp();

  void move(
    String from,
    String to,
    String uci, {
    Piece? promotion,
    bool? isDrop,
  }) => _repo.move(from, to, uci, promotion: promotion, isDrop: isDrop);

  void offerDraw() => _repo.offerDraw();

  void offerRematch() => _repo.offerRematch();

  void offerRevertMove() => _repo.offerRevertMove();

  void sendMove(Move move) => _repo.sendMove(move);
}
