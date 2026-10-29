import 'package:dio/dio.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/utils/providers/file_saver.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/user/data/api/profile_games_api.dart';
import 'package:playchess2earn/src/features/user/data/repositories/profile_games_repository_impl.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_game.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/profile_games_repository.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/export_games_pgn_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/get_profile_games_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'profile_games_provider.g.dart';

/// The server caps one export at 500 games and rejects anything larger.
///
/// Games, not history rows: the history lists every round of a series as a
/// row of its own (EG-490), and the server exports all the rounds of each game
/// id it is sent.
///
/// Mirrored here so a long history produces a file rather than a 400, and the
/// caller is told what it got instead of being handed a quietly short one.
const int pgnExportLimit = 500;

/// `playchess2earn-<name>-<date>.pgn`, in characters a file system will take.
///
/// The server names its own attachment, but the web half saves from bytes it
/// already holds rather than from a navigation, so the name is chosen here.
String pgnFilename(String name) {
  final safe = name
      .replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_')
      .split('_')
      .where((part) => part.isNotEmpty)
      .join('_');

  final stamp = machineStampDate(DateTime.now());

  return 'playchess2earn-${safe.isEmpty ? 'games' : safe}-$stamp.pgn';
}

/// One export: the document, and what the numbers behind it were.
///
/// [requested] and [sent] count games, not rounds, and differ only when a
/// filter matched more games than one export can carry. [pgn] is empty when
/// nothing survived on the server — every requested game was already gone, or
/// none of its rounds had a move in it.
typedef GamesPgnExport = ({String pgn, int requested, int sent});

/// The `/game/**` endpoints require auth, so this uses the authorized Dio.
@riverpod
ProfileGamesRepository profileGamesRepository(Ref ref) {
  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  return ProfileGamesRepositoryImpl(
    api: ProfileGamesApi(
      ref.read(authorizedDioProvider),
      baseUrl: AppConfig.baseurl,
    ),
  );
}

@riverpod
GetProfileGamesUseCase getProfileGamesUseCase(Ref ref) =>
    GetProfileGamesUseCase(
      repository: ref.read(profileGamesRepositoryProvider),
    );

@riverpod
ExportGamesPgnUseCase exportGamesPgnUseCase(Ref ref) =>
    ExportGamesPgnUseCase(repository: ref.read(profileGamesRepositoryProvider));

/// A profile user's finished-game history, newest first.
@riverpod
Future<List<ProfileGame>> profileGames(Ref ref, int userId) =>
    ref.read(getProfileGamesUseCaseProvider).call(userId: userId);

/// Marking and unmarking a game in one's own history (EG-655).
///
/// Writes, then re-reads the history rather than patching the row in place: a
/// star is a rare, deliberate tap, the list it belongs to is a single request,
/// and a local patch would be a second copy of the truth to keep in step. A
/// refused write changes nothing, so the star stays where the server has it.
///
/// keepAlive for the same reason as `ProfileActions`: this is fired from
/// `ref.read(...notifier)` with nothing listening, and an autoDispose notifier
/// would be disposed while the request was still in flight.
@Riverpod(keepAlive: true)
class GameBookmarkActions extends _$GameBookmarkActions {
  @override
  void build() {}

  Future<void> toggle({
    required int userId,
    required String gameId,
    required bool isBookmarked,
  }) async {
    final repository = ref.read(profileGamesRepositoryProvider);

    try {
      if (isBookmarked) {
        await repository.unbookmark(gameId);
      } else {
        await repository.bookmark(gameId);
      }
    } catch (_) {
      // Nothing was written, so nothing is re-read: the star stays as it was
      // rather than claiming a mark the server refused.
      return;
    }

    ref.invalidate(profileGamesProvider(userId));
  }
}

/// Downloading a history as PGN.
///
/// keepAlive for the same reason as `ProfileActions`: this is fired from
/// `ref.read(...notifier)` with nothing listening, and an autoDispose notifier
/// would be disposed while the request was still in flight.
@Riverpod(keepAlive: true)
class GamesPgn extends _$GamesPgn {
  @override
  void build() {}

  /// Exports [gameIds], newest-relevant first, and hands the file to the
  /// platform.
  ///
  /// The ids are the rows the table is *showing* — filtered, sorted, and across
  /// every page, not just the visible one. Over [pgnExportLimit] the leading
  /// slice is taken rather than the request refused: the order is the one the
  /// user chose, so the front of it is the part they were looking at, and the
  /// returned counts let the caller say so out loud.
  ///
  /// The rounds of a series are rows of their own under one game id, and the
  /// server exports every round of each id it is sent — so each game is sent
  /// once, where it first appears, and the cap and the counts are in games.
  Future<GamesPgnExport> export({
    required List<String> gameIds,
    required String filename,
  }) async {
    final games = gameIds.toSet().toList();
    final sending = games.take(pgnExportLimit).toList();

    if (sending.isEmpty) {
      return (pgn: '', requested: 0, sent: 0);
    }

    final pgn = await ref
        .read(exportGamesPgnUseCaseProvider)
        .call(gameIds: sending);

    if (pgn.trim().isNotEmpty) {
      await ref.read(fileSaverProvider)(
        filename: filename,
        text: pgn,
        mimeType: 'application/x-chess-pgn',
      );
    }

    return (pgn: pgn, requested: games.length, sent: sending.length);
  }

  /// Every game in [userId]'s history, as one file named after [name] — what
  /// a rejected appeal offers on the way out. The same export as the history's
  /// button, over the whole history rather than what a table is showing.
  Future<GamesPgnExport> exportHistory({
    required int userId,
    required String name,
  }) async {
    final games = await ref
        .read(getProfileGamesUseCaseProvider)
        .call(userId: userId);

    return export(
      gameIds: games.map((game) => game.id).toList(),
      filename: pgnFilename(name),
    );
  }
}
