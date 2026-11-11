import 'package:flutter/widgets.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/sounds/game_sound.dart';
import 'package:playchess2earn/src/features/settings/integration/providers.dart';

/// Makes the board's sounds for the game [gameId] while it is on the page
/// (EG-733): a piece set down, a piece taken, a check, the end of the game.
///
/// "Move sounds" was a setting nothing read — the project had no way to play
/// a sound at all. It draws nothing of its own; [child] is the page.
class GameSoundEffects extends ConsumerWidget {
  const GameSoundEffects({
    super.key,
    required this._gameId,
    required this._child,
  });

  final String _gameId;
  final Widget _child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    listenForGameSounds(ref, _gameId);

    return _child;
  }
}

/// The listening itself, for a page that is already a consumer and has more
/// than one thing to return. Call it from `build`.
void listenForGameSounds(WidgetRef ref, String gameId) {
  ref.listen(gameStateFeedProvider(gameId), (previous, next) {
    final state = next.value;

    if (state == null) return;

    final sound = gameSoundFor(previous: previous?.value, next: state);

    // Read when the move lands, not when the page was built: the setting can
    // be switched mid-game from the settings in another tab.
    if (sound == null || !ref.read(areMoveSoundsOnProvider)) return;

    ref.read(gameSoundPlayerProvider).play(sound);
  });
}
