// Public surface of the analysis feature for cross-feature composition.
// Consumer: the game feature (its finished-state side rail wraps [AnalysisView],
// feeding result + navigation built from game state).
export 'package:playchess2earn/src/features/analysis/presentation/analysis_inputs.dart';
export 'package:playchess2earn/src/features/analysis/presentation/analysis_view.dart';
// The paid AI analysis' unlock of a round (EG-807), for whichever slot the
// analysis review gives it.
export 'package:playchess2earn/src/features/analysis/presentation/widgets/analysis_unlock_panel.dart'
    show AnalysisUnlockPanel;
export 'package:playchess2earn/src/features/analysis/presentation/widgets/nav_bar.dart';
