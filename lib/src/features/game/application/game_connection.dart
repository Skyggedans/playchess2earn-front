import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/core/network/api/channeled_stomp_client.dart';
import 'package:playchess2earn/src/core/network/providers/stomp.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'game_connection.freezed.dart';
part 'game_connection.g.dart';

/// The player's own connection to a game, as the page sees it.
///
/// Deliberately client-side: while the socket is down the server cannot tell us
/// anything, so the drop, the retries and how long we were away are all
/// measured here.
@Freezed(fromJson: false, toJson: false)
abstract class GameConnectionState with _$GameConnectionState {
  const factory GameConnectionState({
    @Default(true) bool isOnline,

    /// When the connection dropped — the anchor for the grace countdown and
    /// the retry counter. Null while connected.
    DateTime? offlineSince,

    /// How long the last drop lasted, kept after reconnecting so the player can
    /// be told what they missed.
    Duration? lastOfflineFor,

    /// Whether the "back online" notice is still up. Dismissed by the player.
    @Default(false) bool isRestoredNoticeVisible,
  }) = _GameConnectionState;

  const GameConnectionState._();

  /// Which reconnect attempt is running now, counting from the drop.
  int attemptAt(DateTime now) {
    final since = offlineSince;

    if (since == null) return 0;

    final elapsed = now.difference(since);

    return 1 + elapsed.inMilliseconds ~/ retryInterval.inMilliseconds;
  }

  /// How long until the next reconnect attempt.
  Duration nextRetryIn(DateTime now) {
    final since = offlineSince;

    if (since == null) return Duration.zero;

    final elapsed = now.difference(since).inMilliseconds;
    final remainder = elapsed % retryInterval.inMilliseconds;

    return Duration(milliseconds: retryInterval.inMilliseconds - remainder);
  }

  /// The fixed interval the STOMP client retries on.
  static Duration get retryInterval => ChanneledStompClient.reconnectDelay;
}

/// Tracks the realtime connection for one game page, and lets the player force
/// a retry instead of waiting for the next automatic one.
@riverpod
class GameConnection extends _$GameConnection {
  /// Whether a connection has ever been up. Sockets that are still opening are
  /// not a lost connection — without this, opening the page before the first
  /// CONNECTED frame would announce a drop that never happened.
  bool _hasConnected = false;

  @override
  GameConnectionState build(String gameId) {
    // Seeded from the sockets' own state, and only real values are acted on: a
    // page opened a moment before the first connection completes must not read
    // as a drop, or it announces an outage that never happened.
    _hasConnected = ref.read(realtimeConnectionProvider).value ?? false;

    ref.listen(realtimeConnectionProvider, (previous, next) {
      final isConnected = next.value;

      if (isConnected == null) return;

      if (isConnected) {
        _handleConnected();
      } else {
        _handleDropped();
      }
    });

    return const GameConnectionState();
  }

  /// Reconnects both sockets right now rather than waiting out the interval.
  void retryNow() {
    ref.read(channeledStompClientProvider()).reconnectNow();
    ref.read(authorizedChanneledStompClientProvider).reconnectNow();
  }

  void dismissRestoredNotice() =>
      state = state.copyWith(isRestoredNoticeVisible: false);

  void _handleDropped() {
    // A socket that has never been up cannot have dropped, and a second report
    // of the same drop must not restart the countdown.
    if (!_hasConnected || !state.isOnline) return;

    state = state.copyWith(
      isOnline: false,
      offlineSince: DateTime.now(),
      isRestoredNoticeVisible: false,
    );
  }

  void _handleConnected() {
    final since = state.offlineSince;

    _hasConnected = true;

    if (state.isOnline && since == null) return;

    state = GameConnectionState(
      lastOfflineFor: since == null ? null : DateTime.now().difference(since),
      // Nothing to announce if we were never actually away.
      isRestoredNoticeVisible: since != null,
    );
  }
}
