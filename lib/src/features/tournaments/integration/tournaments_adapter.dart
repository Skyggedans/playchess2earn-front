// Joining a tournament from another feature, and the confirmation that goes
// with it. Consumer: sponsor (the featured live event on a brand's page, whose
// "Join now" must enter the arena exactly as the tournament page does).
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';

export 'package:playchess2earn/src/features/tournaments/presentation/dialogs/tournament_join_dialog.dart'
    show showTournamentJoinDialog;

/// Registers the signed-in player in [id], then re-reads the tournament so
/// every surface showing it drops its Join button.
///
/// Two of these, with the same two lines in them, and deliberately so
/// (EG-629): `Ref` and `WidgetRef` are unrelated types that happen to share
/// these members, and the only way to write the body once is to pass
/// `ref.read` and `ref.invalidate` in as a generic function type — which the
/// analyser cannot infer the type arguments of, and which is harder to read
/// than the two lines it removes. **Change both.**
Future<void> joinTournament(Ref ref, String id) async {
  await ref.read(joinTournamentUseCaseProvider).call(tournamentId: id);

  ref.invalidate(tournamentProvider(id));
}

/// [joinTournament] for a widget. A `ConsumerWidget` holds a [WidgetRef],
/// which is a distinct type from a provider's [Ref] and so cannot use the above.
Future<void> joinTournamentFromWidget(WidgetRef ref, String id) async {
  await ref.read(joinTournamentUseCaseProvider).call(tournamentId: id);

  ref.invalidate(tournamentProvider(id));
}
