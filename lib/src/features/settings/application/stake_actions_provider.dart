import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'stake_actions_provider.g.dart';

/// Whether the two actions that can give a staked game away on a single tap —
/// a resignation and a draw offer — ask before they are sent ("Confirm resign
/// & draw offers").
///
/// True while the settings load, on an error, and for a signed-out spectator.
/// The guard is the answer that cannot cost anybody money: a tap that lands
/// before the row arrives must not throw a stake away because the fetch was
/// slow, and the server's own default is on too.
@riverpod
bool areStakeActionsConfirmed(Ref ref) {
  final user = ref.watch(currentUserProvider).value;
  final settings = user == null ? null : ref.watch(userSettingsProvider).value;

  return settings?.confirmResign ?? true;
}

/// Whether the board makes sounds ("Move sounds").
///
/// On while the settings load, on an error and for a signed-out viewer: it is
/// the server's default, and a game that starts silent because a fetch was
/// slow reads as a board that is broken.
@riverpod
bool areMoveSoundsOn(Ref ref) {
  final user = ref.watch(currentUserProvider).value;
  final settings = user == null ? null : ref.watch(userSettingsProvider).value;

  return settings?.moveSounds ?? true;
}
