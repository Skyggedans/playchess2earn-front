import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_command_repository.dart';

class GameCommandsUseCase {
  const GameCommandsUseCase({required this._gameCommandRepository});

  final GameCommandRepository _gameCommandRepository;

  void abort({int? round}) => _gameCommandRepository.abort(round: round);

  Future<void> claimForfeit() => _gameCommandRepository.claimForfeit();

  void acceptDraw({String? offerId, int? round}) =>
      _gameCommandRepository.acceptDraw(offerId: offerId, round: round);

  void acceptRematch({String? offerId, int? round}) =>
      _gameCommandRepository.acceptRematch(offerId: offerId, round: round);

  void acceptRevertMove({String? offerId, int? round}) =>
      _gameCommandRepository.acceptRevertMove(offerId: offerId, round: round);

  void declineDraw({String? offerId, int? round}) =>
      _gameCommandRepository.declineDraw(offerId: offerId, round: round);

  void declineRematch({String? offerId, int? round}) =>
      _gameCommandRepository.declineRematch(offerId: offerId, round: round);

  void declineRevertMove({String? offerId, int? round}) =>
      _gameCommandRepository.declineRevertMove(offerId: offerId, round: round);

  void move(
    String from,
    String to,
    String uci, {
    Piece? promotion,
    int? number,
    int? round,
  }) => _gameCommandRepository.move(
    from,
    to,
    uci,
    promotion: promotion,
    number: number,
    round: round,
  );

  void drop(PieceRole role, String square, {int? number, int? round}) =>
      _gameCommandRepository.drop(role, square, number: number, round: round);

  void offerDraw({int? round}) =>
      _gameCommandRepository.offerDraw(round: round);

  void offerRematch({int? round}) =>
      _gameCommandRepository.offerRematch(round: round);

  void offerRevertMove({int? round}) =>
      _gameCommandRepository.offerRevertMove(round: round);

  void resign({int? round}) => _gameCommandRepository.resign(round: round);

  void addTime({int? round}) => _gameCommandRepository.addTime(round: round);

  void sendMove(Move move) => _gameCommandRepository.sendMove(move);
}
