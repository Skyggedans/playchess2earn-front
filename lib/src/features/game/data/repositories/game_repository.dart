import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/core/network/api/api.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/enums/piece.dart';
import 'package:playchess2earn/src/features/game/data/models/game.dart';
import 'package:playchess2earn/src/core/network/providers/stomp.dart';
import 'package:sprintf/sprintf.dart';

class GameRepository {
  GameRepository(this.ref, this.gameId);

  final String gameId;
  final Ref ref;

  static const _interactionDestination = '/app/game/%s/interaction';
  static const _moveDestination = '/app/game/%s/move';

  StompClientChannel get _gameMoveChannel =>
      ref.read(gameMoveChannelProvider(gameId));

  StompClientChannel get _gameStateChannel =>
      ref.read(gameStateChannelProvider(gameId));

  void abort() {
    final interactionModel = StompGameInteractionModel.cancelGame();
    final interactionModelJson = interactionModel.toJson();

    _gameStateChannel.sink.add((
      sprintf(_interactionDestination, [gameId]),
      body: jsonEncode(interactionModelJson),
      binaryBody: null,
      headers: null,
    ));
  }

  void declineDraw() {
    final interactionModel = StompGameInteractionModel.declineDraw();
    final interactionModelJson = interactionModel.toJson();

    _gameStateChannel.sink.add((
      sprintf(_interactionDestination, [gameId]),
      body: jsonEncode(interactionModelJson),
      binaryBody: null,
      headers: null,
    ));
  }

  void declineRematch() {
    final interactionModel = StompGameInteractionModel.declineRematch();
    final interactionModelJson = interactionModel.toJson();

    _gameStateChannel.sink.add((
      sprintf(_interactionDestination, [gameId]),
      body: jsonEncode(interactionModelJson),
      binaryBody: null,
      headers: null,
    ));
  }

  void declineRevertMove() {
    final interactionModel = StompGameInteractionModel.declineRevertMove();
    final interactionModelJson = interactionModel.toJson();

    _gameStateChannel.sink.add((
      sprintf(_interactionDestination, [gameId]),
      body: jsonEncode(interactionModelJson),
      binaryBody: null,
      headers: null,
    ));
  }

  void acceptDraw() {
    final interactionModel = StompGameInteractionModel.acceptDraw();
    final interactionModelJson = interactionModel.toJson();

    _gameStateChannel.sink.add((
      sprintf(_interactionDestination, [gameId]),
      body: jsonEncode(interactionModelJson),
      binaryBody: null,
      headers: null,
    ));
  }

  void acceptRematch() {
    final interactionModel = StompGameInteractionModel.acceptRematch();
    final interactionModelJson = interactionModel.toJson();

    _gameStateChannel.sink.add((
      sprintf(_interactionDestination, [gameId]),
      body: jsonEncode(interactionModelJson),
      binaryBody: null,
      headers: null,
    ));
  }

  void acceptRevertMove() {
    final interactionModel = StompGameInteractionModel.acceptRevertMove();
    final interactionModelJson = interactionModel.toJson();

    _gameStateChannel.sink.add((
      sprintf(_interactionDestination, [gameId]),
      body: jsonEncode(interactionModelJson),
      binaryBody: null,
      headers: null,
    ));
  }

  void giveUp() {
    final interactionModel = StompGameInteractionModel.giveUp();
    final interactionModelJson = interactionModel.toJson();

    _gameStateChannel.sink.add((
      sprintf(_interactionDestination, [gameId]),
      body: jsonEncode(interactionModelJson),
      binaryBody: null,
      headers: null,
    ));
  }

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

    final moveModelJson = moveModel.toJson();

    _gameMoveChannel.sink.add((
      sprintf(_moveDestination, [gameId]),
      body: jsonEncode(moveModelJson),
      binaryBody: null,
      headers: null,
    ));
  }

  void offerDraw() {
    final interactionModel = StompGameInteractionModel.offerDraw();
    final interactionModelJson = interactionModel.toJson();

    _gameStateChannel.sink.add((
      sprintf(_interactionDestination, [gameId]),
      body: jsonEncode(interactionModelJson),
      binaryBody: null,
      headers: null,
    ));
  }

  void offerRematch() {
    final interactionModel = StompGameInteractionModel.offerRematch();
    final interactionModelJson = interactionModel.toJson();

    _gameStateChannel.sink.add((
      sprintf(_interactionDestination, [gameId]),
      body: jsonEncode(interactionModelJson),
      binaryBody: null,
      headers: null,
    ));
  }

  void offerRevertMove() {
    final interactionModel = StompGameInteractionModel.offerRevertMove();
    final interactionModelJson = interactionModel.toJson();

    _gameStateChannel.sink.add((
      sprintf(_interactionDestination, [gameId]),
      body: jsonEncode(interactionModelJson),
      binaryBody: null,
      headers: null,
    ));
  }

  void sendMove(Move move) {
    final moveModel = StompMoveModel.fromEntity(move);
    final moveModelJson = moveModel.toJson();

    _gameMoveChannel.sink.add((
      sprintf(_moveDestination, [gameId]),
      body: jsonEncode(moveModelJson),
      binaryBody: null,
      headers: null,
    ));
  }
}
