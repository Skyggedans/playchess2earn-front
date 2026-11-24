import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/features/puzzles/data/api/puzzles_api.dart';
import 'package:playchess2earn/src/features/puzzles/data/datasources/puzzle_focus_signals.dart';
import 'package:playchess2earn/src/features/puzzles/data/datasources/puzzle_session_realtime_datasource.dart';
import 'package:playchess2earn/src/features/puzzles/data/repositories/puzzles_repository_impl.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/domain/repositories/puzzles_repository.dart';
import 'package:playchess2earn/src/features/puzzles/domain/usecases/cash_out_puzzle_session_use_case.dart';
import 'package:playchess2earn/src/features/puzzles/domain/usecases/finish_puzzle_session_use_case.dart';
import 'package:playchess2earn/src/features/puzzles/domain/usecases/get_puzzle_hub_use_case.dart';
import 'package:playchess2earn/src/features/puzzles/domain/usecases/get_puzzle_leaderboard_use_case.dart';
import 'package:playchess2earn/src/features/puzzles/domain/usecases/get_puzzle_modes_use_case.dart';
import 'package:playchess2earn/src/features/puzzles/domain/usecases/get_puzzle_session_use_case.dart';
import 'package:playchess2earn/src/features/puzzles/domain/usecases/leave_puzzle_session_use_case.dart';
import 'package:playchess2earn/src/features/puzzles/domain/usecases/request_puzzle_hint_use_case.dart';
import 'package:playchess2earn/src/features/puzzles/domain/usecases/start_free_puzzle_use_case.dart';
import 'package:playchess2earn/src/features/puzzles/domain/usecases/start_puzzle_session_use_case.dart';
import 'package:playchess2earn/src/features/puzzles/domain/usecases/submit_puzzle_move_use_case.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'puzzles_provider.g.dart';

/// Everything a signed-in player does with puzzles carries the JWT.
@riverpod
PuzzlesRepository puzzlesRepository(Ref ref) => PuzzlesRepositoryImpl(
  api: PuzzlesApi(ref.read(authorizedDioProvider), baseUrl: AppConfig.baseurl),
);

/// The mode catalog is public, so the landing page can show it to a guest —
/// the plain dio sends no token and the endpoint permits that.
@riverpod
PuzzlesRepository publicPuzzlesRepository(Ref ref) => PuzzlesRepositoryImpl(
  api: PuzzlesApi(ref.read(dioProvider), baseUrl: AppConfig.baseurl),
);

@riverpod
GetPuzzleHubUseCase getPuzzleHubUseCase(Ref ref) =>
    GetPuzzleHubUseCase(repository: ref.read(puzzlesRepositoryProvider));

@riverpod
GetPuzzleModesUseCase getPuzzleModesUseCase(Ref ref) => GetPuzzleModesUseCase(
  repository: ref.read(publicPuzzlesRepositoryProvider),
);

@riverpod
GetPuzzleLeaderboardUseCase getPuzzleLeaderboardUseCase(Ref ref) =>
    GetPuzzleLeaderboardUseCase(
      repository: ref.read(publicPuzzlesRepositoryProvider),
    );

@riverpod
StartFreePuzzleUseCase startFreePuzzleUseCase(Ref ref) =>
    StartFreePuzzleUseCase(repository: ref.read(puzzlesRepositoryProvider));

@riverpod
StartPuzzleSessionUseCase startPuzzleSessionUseCase(Ref ref) =>
    StartPuzzleSessionUseCase(repository: ref.read(puzzlesRepositoryProvider));

@riverpod
CashOutPuzzleSessionUseCase cashOutPuzzleSessionUseCase(Ref ref) =>
    CashOutPuzzleSessionUseCase(
      repository: ref.read(puzzlesRepositoryProvider),
    );

// Watched, not read: an autoDispose repository read once would lose its
// listener and could be torn down under the request in flight.
@riverpod
FinishPuzzleSessionUseCase finishPuzzleSessionUseCase(Ref ref) =>
    FinishPuzzleSessionUseCase(
      repository: ref.watch(puzzlesRepositoryProvider),
    );

@riverpod
GetPuzzleSessionUseCase getPuzzleSessionUseCase(Ref ref) =>
    GetPuzzleSessionUseCase(repository: ref.read(puzzlesRepositoryProvider));

@riverpod
SubmitPuzzleMoveUseCase submitPuzzleMoveUseCase(Ref ref) =>
    SubmitPuzzleMoveUseCase(repository: ref.read(puzzlesRepositoryProvider));

@riverpod
RequestPuzzleHintUseCase requestPuzzleHintUseCase(Ref ref) =>
    RequestPuzzleHintUseCase(repository: ref.read(puzzlesRepositoryProvider));

@riverpod
LeavePuzzleSessionUseCase leavePuzzleSessionUseCase(Ref ref) =>
    LeavePuzzleSessionUseCase(repository: ref.read(puzzlesRepositoryProvider));

/// The shared scoreboard for one session.
///
/// Authorized because the backend derives participation from the subscribing
/// session, and a puzzle topic is only meaningful to the people in it.
@riverpod
PuzzleSessionRealtimeDataSource puzzleSessionRealtime(
  Ref ref,
  String sessionId,
) => PuzzleSessionRealtimeDataSource(
  ref.watch(authorizedStompChannelProvider('/topic/puzzle/session/$sessionId')),
);

/// Focus and visibility changes on this device, for a paid session's move
/// telemetry (EG-821).
@riverpod
PuzzleFocusSignals puzzleFocusSignals(Ref ref) {
  final signals = createPuzzleFocusSignals();

  ref.onDispose(signals.dispose);

  return signals;
}

/// The hub screen's single round trip.
@riverpod
Future<PuzzleHub> puzzleHub(Ref ref) =>
    ref.read(getPuzzleHubUseCaseProvider).call();

/// The landing page's demo puzzle.
///
/// Public, and served by its own endpoint rather than the solving path — which
/// is what lets it carry a solution without weakening the rule that a real
/// puzzle's answer never leaves the server.
@riverpod
Future<PuzzleDemo> puzzleDemo(Ref ref) =>
    ref.read(publicPuzzlesRepositoryProvider).getDemo();

/// The mode catalog on its own, for surfaces that have no signed-in user.
@riverpod
Future<List<PuzzleModeInfo>> puzzleModes(Ref ref) =>
    ref.read(getPuzzleModesUseCaseProvider).call();
