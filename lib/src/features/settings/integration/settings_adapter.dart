// Public cross-feature settings writes. Consumer: the onboarding wizard, whose
// fair-play step sets the player's "Spectators can see me" default.
import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

/// Stores the "Spectators can see me" default through the settings autosave:
/// awaits [userSettingsProvider]'s future and saves a copyWith of it, because
/// the PUT replaces the whole row.
Future<void> saveShownToSpectators(Ref ref, {required bool isShown}) async {
  final settings = await ref.read(userSettingsProvider.future);

  await ref
      .read(userSettingsProvider.notifier)
      .save(settings.copyWith(isShownToSpectators: isShown));
}
