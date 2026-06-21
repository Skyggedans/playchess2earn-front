// Analysis application surface for cross-feature use.
// Consumer: the game feature's board block, which drives the evaluation bar
// from the analysed eval at the currently-viewed ply.
export 'package:playchess2earn/src/features/analysis/application/providers.dart'
    show gameAnalysisFeedProvider;
export 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart'
    show GameAnalysis, GameAnalysisStatus, MoveAnalysis;
