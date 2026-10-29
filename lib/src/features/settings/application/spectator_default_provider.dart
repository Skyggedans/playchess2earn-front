import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'spectator_default_provider.g.dart';

/// The player's "Spectators can see me" default for a new game. False while
/// settings load, on an error and when signed out: hidden until known.
///
/// The settings' previous value is dropped while they reload or fail: the
/// reload that follows a sign-in on the same tab still holds the last
/// player's row.
@riverpod
bool isShownToSpectatorsByDefault(Ref ref) {
  final user = ref.watch(currentUserProvider).value;

  final settings = user == null
      ? null
      : ref.watch(userSettingsProvider).unwrapPrevious().value;

  return settings?.isShownToSpectators ?? false;
}
