import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/api/api.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/enums/enums.dart';
import 'package:playchess2earn/src/models/models.dart';
import 'package:playchess2earn/src/providers/providers.dart';

class GameRepository {
  GameRepository(
    this.ref,
    this.gameId,
  );

  final String gameId;
  final Ref ref;

  static const _interactionDestination = '/app/game/interaction';
  static const _moveDestination = '/app/game/move';

  StompClientChannel get _gameMoveChannel =>
      ref.read(gameMoveChannelProvider(gameId));

  StompClientChannel get _gameStateChannel =>
      ref.read(gameStateChannelProvider(gameId));

  void cancelDraw() {
    final interactionModel = GameInteractionModel.cancelDraw();
    final interactionModelJson = interactionModel.toJson();

    _gameStateChannel.sink.add((
      '$_interactionDestination/$gameId',
      body: jsonEncode(interactionModelJson),
      binaryBody: null,
      headers: null,
    ));
  }

  void cancelGame() {
    final interactionModel = GameInteractionModel.cancelGame();
    final interactionModelJson = interactionModel.toJson();

    _gameStateChannel.sink.add((
      '$_interactionDestination/$gameId',
      body: jsonEncode(interactionModelJson),
      binaryBody: null,
      headers: null,
    ));
  }

  void cancelRevertMove() {
    final interactionModel = GameInteractionModel.cancelRevertMove();
    final interactionModelJson = interactionModel.toJson();

    _gameStateChannel.sink.add((
      '$_interactionDestination/$gameId',
      body: jsonEncode(interactionModelJson),
      binaryBody: null,
      headers: null,
    ));
  }

  void confirmDraw() {
    final interactionModel = GameInteractionModel.confirmDraw();
    final interactionModelJson = interactionModel.toJson();

    _gameStateChannel.sink.add((
      '$_interactionDestination/$gameId',
      body: jsonEncode(interactionModelJson),
      binaryBody: null,
      headers: null,
    ));
  }

  void confirmRevertMove() {
    final interactionModel = GameInteractionModel.cancelRevertMove();
    final interactionModelJson = interactionModel.toJson();

    _gameStateChannel.sink.add((
      '$_interactionDestination/$gameId',
      body: jsonEncode(interactionModelJson),
      binaryBody: null,
      headers: null,
    ));
  }

  void giveUp() {
    final interactionModel = GameInteractionModel.giveUp();
    final interactionModelJson = interactionModel.toJson();

    _gameStateChannel.sink.add((
      '$_interactionDestination/$gameId',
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
  }) {
    final moveModel = MoveModel(
      fromSquare: from,
      toSquare: to,
      uci: uci,
      san: san,
      promotion: promotion?.symbol,
    );

    final moveModelJson = moveModel.toJson();

    _gameMoveChannel.sink.add((
      '$_moveDestination/$gameId',
      body: jsonEncode(moveModelJson),
      binaryBody: null,
      headers: null,
    ));
  }

  void offerDraw() {
    final interactionModel = GameInteractionModel.offerDraw();
    final interactionModelJson = interactionModel.toJson();

    _gameStateChannel.sink.add((
      '$_interactionDestination/$gameId',
      body: jsonEncode(interactionModelJson),
      binaryBody: null,
      headers: null,
    ));
  }

  void offerRevertMove() {
    final interactionModel = GameInteractionModel.offerRevertMove();
    final interactionModelJson = interactionModel.toJson();

    _gameStateChannel.sink.add((
      '$_interactionDestination/$gameId',
      body: jsonEncode(interactionModelJson),
      binaryBody: null,
      headers: null,
    ));
  }

  void sendMove(Move move) {
    final moveModel = MoveModel.fromEntity(move);
    final moveModelJson = moveModel.toJson();

    _gameMoveChannel.sink.add((
      '$_moveDestination/$gameId',
      body: jsonEncode(moveModelJson),
      binaryBody: null,
      headers: null,
    ));
  }
}
