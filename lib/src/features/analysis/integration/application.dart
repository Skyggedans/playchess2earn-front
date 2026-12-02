// Analysis application surface for cross-feature use.
// Consumer: the game feature's board block, which drives the evaluation bar
// from the analysed eval at the currently-viewed ply, and draws the engine's
// line the analysis panel opened on the board (EG-796).
export 'package:playchess2earn/src/features/analysis/application/providers.dart'
    show gameAnalysisFeedProvider;
export 'package:playchess2earn/src/features/analysis/domain/analysis_variation.dart';
export 'package:playchess2earn/src/features/analysis/domain/engine_line.dart'
    show VariationBoard, variationBoardOf;
export 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart'
    show GameAnalysis, GameAnalysisStatus, MoveAnalysis, MoveSide;
