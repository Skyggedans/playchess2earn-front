import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/settings/integration/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'spectator_access.g.dart';

/// Whether spectators may see this player in game [gameId] — their camera,
/// microphone and screen together. The room lets them through, or holds them
/// back at the SFU; the opponent and the recording see the player either way.
///
/// The choice made during this game, stored on this device so a reload keeps
/// it; until one is made, the player's settings default, which is false while
/// it is not yet known. Synchronous state with an asynchronous load behind it,
/// as the game layout's: the room asks before its first publish, and the
/// stored choice arrives a tick later. A change applies at once and is
/// written behind it.
@riverpod
class SpectatorAccess extends _$SpectatorAccess {
  /// The choice made for this game, read back from this device or set since,
  /// once known.
  ///
  /// Kept across rebuilds: a default that changes mid-game — settings that
  /// load late, or reload after a failed save — must not undo it, not even for
  /// the tick a second read would take, or the room would let spectators in
  /// for that tick.
  bool? _choice;

  @override
  bool build(String gameId) {
    final choice = _choice;

    if (choice != null) return choice;

    ref.read(getSpectatorAccessUseCaseProvider).call(gameId).then((stored) {
      // A flip made since this build knows better than the read it raced.
      if (stored == null || !ref.mounted || _choice != null) return;

      _choice = stored;
      state = stored;
    }).ignore();

    return ref.watch(isShownToSpectatorsByDefaultProvider);
  }

  void set({required bool isVisible}) {
    _choice = isVisible;
    state = isVisible;

    ref
        .read(saveSpectatorAccessUseCaseProvider)
        .call(gameId, isVisible: isVisible)
        .ignore();
  }
}
