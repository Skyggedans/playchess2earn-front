// Public puzzles providers exposed for cross-feature composition.
// Consumer: the landing's "Solve a puzzle" demo, which runs on the public demo
// endpoint — the one place a solution is allowed to reach a client, because
// nothing there is rated, scored or paid.
export 'package:playchess2earn/src/features/puzzles/application/puzzles_provider.dart'
    show puzzleDemoProvider;
export 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart'
    show PuzzleDemo;
