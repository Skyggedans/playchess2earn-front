import 'dart:async';

import 'package:livekit_client/livekit_client.dart';
import 'package:playchess2earn/src/features/lobby/integration/lobby_adapter.dart';
import 'package:playchess2earn/src/features/matchmaking/integration/matchmaking_adapter.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/lobby_status.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'capture_grant.g.dart';

/// What seating a player at a table came to.
sealed class CaptureSeating<T> {
  const CaptureSeating();
}

/// The server took the seat; [result] is what its call returned.
final class CaptureSeated<T> extends CaptureSeating<T> {
  const CaptureSeated(this.result);

  final T result;
}

/// No grant was given — the browser did not hand over everything a Full table
/// captures, or a grant already belongs to another seat — so the server was
/// never asked.
final class CaptureSeatRefused<T> extends CaptureSeating<T> {
  const CaptureSeatRefused(this.refusal);

  final CaptureRefusal refusal;
}

/// How often a grant held for a waiting table asks whether the table is still
/// there.
const _recheckEvery = Duration(seconds: 60);

/// The refusal of a second Full table while a grant belongs to one.
const _tableHeld = CaptureRefusal(isTableHeld: true);

/// The refusal of a grant whose screen the browser ended before it was taken.
const _screenEnded = CaptureRefusal(missing: {.screen});

/// The capture a click obtained for a Full table, held for the whole app until
/// the table's game room publishes it.
///
/// The screen cannot be asked for again without a fresh click, so the tracks
/// are kept rather than released and re-opened. A grant belongs to one seat —
/// see [CaptureSeat] — from the click that seats it, and while it does, a
/// request for another Full table is refused on the client, saving a prompt
/// the server would refuse anyway. The client only knows the grants it holds:
/// after [handOver] or a reload nothing is held, and the server's own refusal
/// is the rule.
///
/// A seat that waits holds the screen alone; see [holdFor].
///
/// A held grant does not outlive its seat. A seat the server refused, a
/// sign-out, and a waiting table that went away without this client's own
/// cancel each let it go. A screen share the browser ends while its owner
/// waits withdraws the lobby game, or leaves the search, and says so through
/// [CaptureWithdrawnNotifier]; at a seated game the server's lapse rule takes
/// over.
///
/// Known limit: a game that started is let go of only by its room's
/// [handOver], a sign-out or a reload. Nothing here reads a game's end — the
/// lobby reports a started game as accepted for good — so a board its player
/// never opens keeps what the grant holds, the screen at least, and refuses
/// the next Full table, until then.
@Riverpod(keepAlive: true)
class CaptureGrantNotifier extends _$CaptureGrantNotifier {
  /// The request still in the browser's prompts, shared by every press.
  Future<CaptureGrantOutcome>? _asking;

  /// Whether a seat is between its click and the server's answer. Its grant is
  /// still pending, but it already belongs to that seat: handed to a second
  /// table, it would be let go on that table's refusal, or taken from the
  /// first on its success.
  bool _isSeating = false;

  /// The grant whose tracks this notifier owns. The same tracks as [state],
  /// readable where [state] is not: a dispose callback may not touch `ref`.
  CaptureGrant? _owned;

  /// Counts the grants taken, so work that outlives an await — a withdrawal,
  /// a leave, a re-check — can tell whether the grant it began for is still
  /// the one held. A number rather than a track: a source a grant does not
  /// carry is null in every grant, and two nulls are always the same.
  int _generation = 0;

  void Function()? _stopWatchingScreen;
  Timer? _recheck;

  @override
  CaptureGrant? build() {
    ref
      ..listen(currentUserProvider, (previous, next) {
        // The first load is nobody leaving; only a known player changing is.
        final wasKnown = previous?.hasValue ?? false;

        if (!wasKnown || next.isLoading) return;

        if (previous?.value?.id != next.value?.id) unawaited(release());
      })
      ..onDispose(() {
        _recheck?.cancel();
        _stopWatchingScreen?.call();

        if (_owned case final owned?) unawaited(_stop(owned));
      });

    return null;
  }

  /// Asks the browser for a Full table's capture. Must be the first await of
  /// the click: the screen picker needs the click's user activation.
  ///
  /// Returns the request still in the browser's prompts when there is one, so
  /// a second press never opens a second picker. Reuses a pending grant unless
  /// its screen is lost, which is released and asked for anew. Refuses as
  /// held while a seat's server call is out, or while the grant belongs to
  /// any other seat — and re-checks a waiting one in the background, so a
  /// table that went away elsewhere does not keep refusing. Asks otherwise.
  Future<CaptureGrantOutcome> request() {
    if (_isSeating) return Future.value(const .refused(_tableHeld));

    return _request();
  }

  Future<CaptureGrantOutcome> _request() {
    if (_asking case final asking?) return asking;

    final held = state;

    if (held != null && held.seat is! PendingCaptureSeat) {
      unawaited(recheckWaiting());

      return Future.value(const .refused(_tableHeld));
    }

    if (held != null && !held.isScreenLost) {
      return Future.value(CaptureGrantOutcome.granted(held));
    }

    // Released without waiting for the tracks to stop: nothing may be awaited
    // before the picker opens.
    if (held != null) unawaited(release());

    return _asking = _ask();
  }

  /// Seats the player through [call], asking for the capture first when the
  /// table [isRecordable].
  ///
  /// Off: [call] gets null, and nothing is asked or held. Full: one seat at a
  /// time — a second one before the first has its answer is refused as held,
  /// with no prompt and no call. A refused grant never makes the call; [call]
  /// gets whether a screen was granted, and a seat it fails to take lets a
  /// pending grant go before the error is rethrown — even when the page that
  /// asked is already gone. A seat taken holds the grant for [seatOf] its
  /// result.
  ///
  /// Unlike [request], a second seat does not share a request still in the
  /// browser's prompts: it is refused as held too. A control that seats must
  /// therefore turn busy in its press, before calling this — otherwise an
  /// impatient double press tells its player they already hold a Full table.
  Future<CaptureSeating<T>> seat<T>({
    required bool isRecordable,
    required Future<T> Function(bool? screenCapable) call,
    required CaptureSeat Function(T result) seatOf,
  }) async {
    if (!isRecordable) return CaptureSeated(await call(null));

    if (_isSeating) return CaptureSeatRefused(_tableHeld);

    _isSeating = true;

    try {
      switch (await _request()) {
        case CaptureRefused(:final refusal):
          return CaptureSeatRefused(refusal);
        case CaptureGranted(:final grant):
          final T result;

          try {
            result = await call(grant.isScreenCapable);
          } catch (_) {
            await _releasePending();
            rethrow;
          }

          holdFor(seatOf(result));

          return CaptureSeated(result);
      }
    } finally {
      _isSeating = false;
    }
  }

  /// Holds the grant for [seat]. A grant whose screen is already lost acts on
  /// it at once: a waiting table is withdrawn, a search is left.
  ///
  /// A seat that waits — a lobby game, a challenge, a search — keeps only the
  /// screen: the camera and the microphone are stopped at once, so no camera
  /// light burns while the creator waits, and the game's room opens them when
  /// it starts. The click has already asked for them, and the browser
  /// remembers that answer, so the room asks nothing again. A seat at a game
  /// that starts at once keeps all three for its room.
  void holdFor(CaptureSeat seat) {
    final held = state;

    if (held == null) return;

    final isWaiting = switch (seat) {
      WaitingCaptureSeat() || SearchingCaptureSeat() => true,
      PendingCaptureSeat() || SeatedCaptureSeat() => false,
    };

    final next = isWaiting
        ? held.copyWith(seat: seat, camera: null, microphone: null)
        : held.copyWith(seat: seat);

    _owned = next;
    state = next;
    _recheckWhileWaiting(seat);

    if (isWaiting) {
      unawaited(_stopTracks([?held.camera, ?held.microphone]));
    }

    if (next.isScreenLost) unawaited(_settleLostScreen(seat));
  }

  /// Lets the grant go when it is still pending — asked in a click whose seat
  /// was never taken. A seat whose server call is still out keeps it: that
  /// seat lets it go itself if the server refuses it.
  Future<void> abandon() async {
    if (!_isSeating) await _releasePending();
  }

  /// Gives the grant held for [gameId] to that game's room, once.
  ///
  /// Forgotten here and not stopped: the room publishes the tracks the grant
  /// still carries, opens the camera and the microphone a waiting seat
  /// stopped, and from then on LiveKit owns them. A screen already lost is
  /// stopped and left out. Null when nothing is held for [gameId].
  CaptureGrant? handOver(String gameId) {
    final held = state;

    if (held == null || !_isHeldFor(held.seat, gameId)) return null;

    _forget();

    if (!held.isScreenLost) return held;

    unawaited(held.screen?.stop());

    return held.copyWith(screen: null);
  }

  /// Lets the grant go when it is held for [gameId], waiting or seated.
  Future<void> releaseFor(String gameId) async {
    final held = state;

    if (held != null && _isHeldFor(held.seat, gameId)) await release();
  }

  /// Lets the grant go when it is held for a search.
  Future<void> releaseSearch() async {
    if (state?.seat is SearchingCaptureSeat) await release();
  }

  /// Stops every held track and forgets the grant. Safe to call twice.
  Future<void> release() async {
    final owned = _owned;

    if (owned == null) return;

    _forget();
    await _stop(owned);
  }

  /// Asks whether the table a waiting grant is held for is still there.
  ///
  /// Canceled or gone — a declined challenge, a server expiry, a cancel from
  /// another device — lets the grant go and announces nothing: this client
  /// did not withdraw it. Waiting, accepted, or no answer keeps it.
  ///
  /// Run every [_recheckEvery] while a waiting seat is held, and after every
  /// refusal as held. Accepted ends the minute's re-check: a started game
  /// reads as accepted for good, so asking again would tell nothing new.
  Future<void> recheckWaiting() async {
    final held = state;
    final seat = held?.seat;

    if (held == null || seat is! WaitingCaptureSeat) return;

    final generation = _generation;
    final LobbyStatus? status;

    try {
      status = await lobbyGameStatus(ref, seat.gameId);
    } catch (_) {
      return;
    }

    if (!ref.mounted) return;

    final isGone = status == null || status == .canceled;

    if (isGone) {
      await _releaseIfStill(generation);
    } else if (status == .accepted && _isStillHeld(generation, seat)) {
      _stopRechecking();
    }
  }

  Future<void> _releasePending() async {
    if (state?.seat is PendingCaptureSeat) await release();
  }

  Future<CaptureGrantOutcome> _ask() async {
    try {
      final outcome = await ref.read(requestCaptureGrantUseCaseProvider)(
        isScreenCapable: ref.read(isScreenCaptureSupportedProvider),
      );

      if (outcome case CaptureGranted(:final grant)) return _take(grant);

      return outcome;
    } finally {
      _asking = null;
    }
  }

  /// Holds [grant] and listens for its screen's end.
  ///
  /// A screen the browser ended during the camera or the microphone prompt,
  /// before anything listened, refuses the grant as the screen missing: its
  /// `ended` has fired and will not fire again, and a seat declared
  /// screen-capable on it would wait, or sit at a started game, with no screen.
  /// Its tracks are stopped and no server call is made.
  Future<CaptureGrantOutcome> _take(CaptureGrant grant) async {
    if (!ref.mounted) {
      unawaited(_stop(grant));

      return .granted(grant);
    }

    final screen = grant.screen;
    final devices = ref.read(captureDevicesRepositoryProvider);

    // Checked and then listened to with nothing awaited in between, so an end
    // is either seen here or heard by the listener.
    if (screen != null && devices.hasEnded(screen)) {
      await _stop(grant);

      return const .refused(_screenEnded);
    }

    _generation++;
    _owned = grant;
    state = grant;

    if (screen != null) {
      _stopWatchingScreen = devices.whenEnded(screen, _onScreenEnded);
    }

    return .granted(grant);
  }

  void _onScreenEnded() {
    _stopWatchingScreen?.call();
    _stopWatchingScreen = null;

    final held = state;

    if (held == null) return;

    state = held.copyWith(isScreenLost: true);
    unawaited(_settleLostScreen(held.seat));
  }

  /// A pending grant is settled once its seat is known; at a seated game the
  /// server's lapse rule takes over.
  Future<void> _settleLostScreen(CaptureSeat seat) => switch (seat) {
    WaitingCaptureSeat(:final gameId) => _withdraw(gameId),
    SearchingCaptureSeat() => _leaveSearch(),
    PendingCaptureSeat() || SeatedCaptureSeat() => Future.value(),
  };

  /// Withdraws the waiting table through the lobby's own cancel, which refunds
  /// the stake. A cancel the server refuses — the game has started — withdrew
  /// nothing and says nothing.
  Future<void> _withdraw(String gameId) async {
    final generation = _generation;
    final isWithdrawn = await _succeeds(() => cancelLobbyGame(ref, gameId));

    if (!ref.mounted) return;

    if (isWithdrawn) {
      ref.read(captureWithdrawnProvider.notifier).announce(.lobbyGame);
    }

    await _releaseIfStill(generation);
  }

  /// Leaves the search. One the server would not let go of left nothing, so
  /// it says nothing either.
  Future<void> _leaveSearch() async {
    final generation = _generation;
    final hasLeft = await _succeeds(() => leaveMatchmaking(ref));

    if (!ref.mounted) return;

    if (hasLeft) ref.read(captureWithdrawnProvider.notifier).announce(.search);

    await _releaseIfStill(generation);
  }

  /// Releases the grant taken as [generation] unless it was handed over or
  /// replaced meanwhile.
  Future<void> _releaseIfStill(int generation) async {
    if (generation == _generation) await release();
  }

  /// Whether the grant taken as [generation] is still held, for [seat]: a
  /// re-check that answers after the seat changed speaks of another table.
  bool _isStillHeld(int generation, CaptureSeat seat) =>
      generation == _generation && state?.seat == seat;

  void _recheckWhileWaiting(CaptureSeat seat) {
    _recheck?.cancel();
    _recheck = seat is WaitingCaptureSeat
        ? Timer.periodic(_recheckEvery, (_) => unawaited(recheckWaiting()))
        : null;
  }

  void _stopRechecking() {
    _recheck?.cancel();
    _recheck = null;
  }

  /// Stops listening and forgets the grant, leaving its tracks alone.
  void _forget() {
    _owned = null;
    _stopWatchingScreen?.call();
    _stopWatchingScreen = null;
    _stopRechecking();

    if (ref.mounted) state = null;
  }

  static bool _isHeldFor(CaptureSeat seat, String gameId) => switch (seat) {
    WaitingCaptureSeat(gameId: final id) ||
    SeatedCaptureSeat(gameId: final id) => id == gameId,
    PendingCaptureSeat() || SearchingCaptureSeat() => false,
  };

  static Future<bool> _succeeds(Future<void> Function() action) async {
    try {
      await action();

      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> _stop(CaptureGrant grant) =>
      _stopTracks([?grant.camera, ?grant.microphone, ?grant.screen]);

  static Future<void> _stopTracks(List<LocalTrack> tracks) async {
    await Future.wait(tracks.map((track) => track.stop()));
  }
}

/// Why the player's waiting table or search was just taken away — their
/// screen share stopped — for the shell to say, once.
@Riverpod(keepAlive: true)
class CaptureWithdrawnNotifier extends _$CaptureWithdrawnNotifier {
  @override
  CaptureWithdrawal? build() => null;

  void announce(CaptureWithdrawal withdrawal) => state = withdrawal;

  void clear() => state = null;
}
