import 'package:playchess2earn/src/features/analysis/data/models/game_analysis_model.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';

/// Maps the wire model to the domain entity. The server's `status` / `judgment`
/// / `side` are loose strings; unknown values degrade gracefully (status →
/// failed, judgment → sound move, side → white).
GameAnalysis gameAnalysisModelToGameAnalysis(GameAnalysisModel model) {
  return GameAnalysis(
    status: _statusFromString(model.status),
    engine: model.engine,
    depth: model.depth,
    moveTimeMs: model.moveTimeMs,
    moves: model.moves.map(_moveToEntity).toList(),
    white: model.white == null ? null : _playerToEntity(model.white!),
    black: model.black == null ? null : _playerToEntity(model.black!),
  );
}

MoveAnalysis _moveToEntity(MoveAnalysisModel model) {
  return MoveAnalysis(
    ply: model.ply,
    side: model.side == 'black' ? MoveSide.black : MoveSide.white,
    san: model.san,
    uci: model.uci,
    cp: model.cp,
    mate: model.mate,
    bestMove: model.bestMove,
    cpLoss: model.cpLoss,
    quality: _qualityFromString(model.judgment),
    fen: model.fen,
  );
}

PlayerAccuracy _playerToEntity(PlayerAccuracyModel model) {
  return PlayerAccuracy(
    accuracy: model.accuracy,
    acpl: model.acpl,
    inaccuracies: model.inaccuracies,
    mistakes: model.mistakes,
    blunders: model.blunders,
  );
}

GameAnalysisStatus _statusFromString(String status) => switch (status) {
  'PENDING' => .pending,
  'READY' => .ready,
  _ => .failed,
};

MoveQuality? _qualityFromString(String? judgment) => switch (judgment) {
  'inaccuracy' => .inaccuracy,
  'mistake' => .mistake,
  'blunder' => .blunder,
  _ => null,
};
