import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'board_preferences_provider.g.dart';

/// Interactive-board behaviour toggles: whether premoves are allowed and whether
/// promotions auto-queen (skipping the piece picker).
typedef BoardPreferences = ({bool premove, bool autoQueen});

/// The premove / auto-queen preferences derived from the signed-in user's
/// settings. Both default to false while settings load, on error, or for
/// signed-out spectators — so no board silently premoves or auto-queens before
/// we know the user's choice.
@riverpod
BoardPreferences boardPreferences(Ref ref) {
  final user = ref.watch(currentUserProvider).value;
  final settings = user == null ? null : ref.watch(userSettingsProvider).value;

  return (
    premove: settings?.premove ?? false,
    autoQueen: settings?.autoQueen ?? false,
  );
}
