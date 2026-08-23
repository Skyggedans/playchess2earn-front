import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'tournament_reminder_controller.g.dart';

/// "Remind me" on a tournament, held optimistically.
///
/// The server owns the truth — every schedule row carries `isReminded` — but a
/// round trip before the button changes reads as a dead tap. So the toggle is
/// recorded here immediately, the call goes out, and a failure drops the
/// override so the row falls back to what the server last said.
///
/// Keyed by tournament id rather than one provider per row: the schedule is a
/// list, and a family of notifiers would be a subscription per line.
@riverpod
class TournamentReminderController extends _$TournamentReminderController {
  @override
  IMap<String, bool> build() => const IMapConst({});

  /// Whether [tournamentId] is reminded, preferring an in-flight toggle over
  /// [fromServer].
  bool isReminded(String tournamentId, {required bool fromServer}) =>
      state[tournamentId] ?? fromServer;

  /// Flips the reminder. Rethrows so the caller can say what went wrong.
  Future<void> toggle(String tournamentId, {required bool isReminded}) async {
    state = state.add(tournamentId, !isReminded);

    try {
      if (isReminded) {
        await ref
            .read(clearTournamentReminderUseCaseProvider)
            .call(tournamentId);
      } else {
        await ref.read(setTournamentReminderUseCaseProvider).call(tournamentId);
      }
    } catch (_) {
      state = state.remove(tournamentId);

      rethrow;
    }
  }
}
