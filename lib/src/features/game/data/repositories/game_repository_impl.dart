import 'package:playchess2earn/src/features/game/data/datasources/game_remote_datasource.dart';
import 'package:playchess2earn/src/features/game/data/datasources/game_realtime_datasource.dart';
import 'package:playchess2earn/src/features/game/data/mappers/game_mapper.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_repository.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/enums/piece.dart';
import 'package:playchess2earn/src/features/game/data/models/game.dart';
import 'package:sprintf/sprintf.dart';

class GameRepositoryImpl implements GameRepository {
  GameRepositoryImpl({
    required GameRemoteDataSource remoteDataSource,
    required GameRealtimeDataSource realtimeDataSource,
    required this.gameId,
  }) : _remoteDataSource = remoteDataSource,
       _realtimeDataSource = realtimeDataSource;

  final String gameId;
  final GameRemoteDataSource _remoteDataSource;
  final GameRealtimeDataSource _realtimeDataSource;

  static const _interactionDestination = '/app/game/%s/interaction';
  static const _moveDestination = '/app/game/%s/move';

  @override
  Future<Game> getById(String id) async {
    return gameModelToGame(await _remoteDataSource.getById(id));
  }

  void _sendInteraction(StompGameInteractionModel interaction) {
    _realtimeDataSource.sendInteraction(
      destination: sprintf(_interactionDestination, [gameId]),
      interaction: interaction,
    );
  }

  @override
  void abort() {
    _sendInteraction(StompGameInteractionModel.cancelGame());
  }

  @override
  void declineDraw() {
    _sendInteraction(StompGameInteractionModel.declineDraw());
  }

  @override
  void declineRematch() {
    _sendInteraction(StompGameInteractionModel.declineRematch());
  }

  @override
  void declineRevertMove() {
    _sendInteraction(StompGameInteractionModel.declineRevertMove());
  }

  @override
  void acceptDraw() {
    _sendInteraction(StompGameInteractionModel.acceptDraw());
  }

  @override
  void acceptRematch() {
    _sendInteraction(StompGameInteractionModel.acceptRematch());
  }

  @override
  void acceptRevertMove() {
    _sendInteraction(StompGameInteractionModel.acceptRevertMove());
  }

  @override
  void giveUp() {
    _sendInteraction(StompGameInteractionModel.giveUp());
  }

  @override
  void move(
    String from,
    String to,
    String uci, {
    String? san,
    Piece? promotion,
    bool? isDrop,
  }) {
    final moveModel = StompMoveModel(
      fromSquare: from,
      toSquare: to,
      uci: uci,
      san: san,
      promotion: promotion?.symbol,
      isDrop: isDrop,
    );

    _realtimeDataSource.sendMove(
      destination: sprintf(_moveDestination, [gameId]),
      move: moveModel,
    );
  }

  @override
  void offerDraw() {
    _sendInteraction(StompGameInteractionModel.offerDraw());
  }

  @override
  void offerRematch() {
    _sendInteraction(StompGameInteractionModel.offerRematch());
  }

  @override
  void offerRevertMove() {
    _sendInteraction(StompGameInteractionModel.offerRevertMove());
  }

  @override
  void sendMove(Move move) {
    final moveModel = StompMoveModel.fromEntity(move);
    _realtimeDataSource.sendMove(
      destination: sprintf(_moveDestination, [gameId]),
      move: moveModel,
    );
  }

  @override
  Stream<GameState> watchState() {
    return _realtimeDataSource.watchState().map(
      (gameState) => gameState.toEntity(),
    );
  }
}
