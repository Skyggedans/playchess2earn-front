import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/clock/low_time.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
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

/// Counts the last ten seconds of the player's own clock aloud, one tick a
/// second (EG-733), so the time is known without looking away from the board.
///
/// A hook, because unlike a move this is not a change of the game's state:
/// nothing arrives from the server while a clock runs down. It polls only
/// while there is a clock of the viewer's to run down at all.
void useLowTimeTick(WidgetRef ref, String gameId) {
  final lastSecond = useRef<int?>(null);

  final hasOwnClock = ref.watch(
    gameStateFeedProvider(gameId).select((feed) {
      final state = feed.value;

      return state != null &&
          !state.isSpectator &&
          state.ownSide != null &&
          (state.status?.isLive ?? false) &&
          state.lobbyGame?.timeLimit == .limited;
    }),
  );

  useInterval(() {
    final state = ref.read(gameStateFeedProvider(gameId)).value;

    if (state == null) return;

    final second = lowTimeSecondOf(state, clock.now());

    if (second == lastSecond.value) return;

    lastSecond.value = second;

    if (second == null || !ref.read(areMoveSoundsOnProvider)) return;

    ref.read(gameSoundPlayerProvider).play(.tick);
  }, hasOwnClock ? const Duration(milliseconds: 200) : Duration.zero);
}
