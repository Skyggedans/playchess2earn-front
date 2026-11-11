import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';

/// Public adapter: files a report about the game [gameId] with the Tribunal,
/// in the reporter's own words.
///
/// The same complaint the result card's dispute files. Consumer: the profile's
/// "Report player", which reports a player through a game the two played
/// (EG-734) — a report with no game gives a panel nothing to judge.
Future<void> fileGameReport(
  WidgetRef ref, {
  required String gameId,
  required String reason,
}) => ref.read(fileDisputeUseCaseProvider).call(gameId: gameId, reason: reason);
