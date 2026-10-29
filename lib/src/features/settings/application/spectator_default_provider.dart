import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'spectator_default_provider.g.dart';

/// The player's "Spectators can see me" default for a new game. False while
/// settings load, on an error and when signed out: hidden until known.
@riverpod
bool isShownToSpectatorsByDefault(Ref ref) {
  final user = ref.watch(currentUserProvider).value;
  final settings = user == null ? null : ref.watch(userSettingsProvider).value;

  return settings?.isShownToSpectators ?? false;
}
