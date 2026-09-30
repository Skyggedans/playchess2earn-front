import 'package:playchess2earn/src/features/game/data/datasources/game_command_realtime_datasource.dart';
import 'package:playchess2earn/src/features/game/data/datasources/game_remote_datasource.dart';
import 'package:playchess2earn/src/features/game/data/mappers/game_mapper.dart';
import 'package:playchess2earn/src/features/game/data/models/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_command_repository.dart';
import 'package:sprintf/sprintf.dart';

class GameCommandRepositoryImpl implements GameCommandRepository {
  GameCommandRepositoryImpl({
    required this._realtimeDataSource,
    required this._remoteDataSource,
    required this._gameId,
  });

  final String _gameId;
  final GameCommandRealtimeDataSource _realtimeDataSource;

  // Claiming a forfeit is the one command that isn't a board interaction: it
  // settles money, so it goes over the authenticated REST call rather than the
  // game's STOMP channel.
  final GameRemoteDataSource _remoteDataSource;

  static const _interactionDestination = '/app/game/%s/interaction';
  static const _moveDestination = '/app/game/%s/move';

  void _sendInteraction(StompGameInteractionModel interaction) {
    _realtimeDataSource.sendInteraction(
      destination: sprintf(_interactionDestination, [_gameId]),
      interaction: interaction,
    );
  }

  @override
  void abort() => _sendInteraction(StompGameInteractionModel.cancelGame());

  @override
  Future<void> claimForfeit() => _remoteDataSource.claimForfeit(_gameId);

  @override
  void acceptDraw() => _sendInteraction(StompGameInteractionModel.acceptDraw());

  @override
  void acceptRematch() =>
      _sendInteraction(StompGameInteractionModel.acceptRematch());

  @override
  void acceptRevertMove() =>
      _sendInteraction(StompGameInteractionModel.acceptRevertMove());

  @override
  void declineDraw() =>
      _sendInteraction(StompGameInteractionModel.declineDraw());

  @override
  void declineRematch() =>
      _sendInteraction(StompGameInteractionModel.declineRematch());

  @override
  void declineRevertMove() =>
      _sendInteraction(StompGameInteractionModel.declineRevertMove());

  @override
  void move(
    String from,
    String to,
    String uci, {
    String? san,
    Piece? promotion,
    int? number,
  }) {
    _sendMove(
      StompMoveModel(
        fromSquare: from,
        toSquare: to,
        uci: uci,
        san: san,
        promotion: promotion?.symbol,
        number: number,
      ),
    );
  }

  @override
  void drop(PieceRole role, String square, {int? number}) {
    _sendMove(
      StompMoveModel(
        toSquare: square,
        uci: '${_letterOf(role)}@$square',
        isDrop: true,
        number: number,
      ),
    );
  }

  @override
  void offerDraw() => _sendInteraction(StompGameInteractionModel.offerDraw());

  @override
  void offerRematch() =>
      _sendInteraction(StompGameInteractionModel.offerRematch());

  @override
  void offerRevertMove() =>
      _sendInteraction(StompGameInteractionModel.offerRevertMove());

  @override
  void resign() => _sendInteraction(StompGameInteractionModel.resign());

  @override
  void addTime() => _sendInteraction(StompGameInteractionModel.addTime());

  @override
  void sendMove(Move move) => _sendMove(moveToStompMoveModel(move));

  void _sendMove(StompMoveModel move) {
    _realtimeDataSource.sendMove(
      destination: sprintf(_moveDestination, [_gameId]),
      move: move,
    );
  }
}

/// A role as the server's UCI spells it: upper case, whichever side drops.
String _letterOf(PieceRole role) => switch (role) {
  .pawn => 'P',
  .knight => 'N',
  .bishop => 'B',
  .rook => 'R',
  .queen => 'Q',
  .king => 'K',
};
