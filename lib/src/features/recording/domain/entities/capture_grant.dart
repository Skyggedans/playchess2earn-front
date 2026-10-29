import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:livekit_client/livekit_client.dart';

part 'capture_grant.freezed.dart';

/// One device a Full game captures.
///
/// Declared in the order a sentence names them in — camera, screen, microphone
/// — so a refusal can list what is missing by walking the values.
enum CaptureSource { camera, screen, microphone }

/// What a screen share that stopped took out of the lobby.
enum CaptureWithdrawal { lobbyGame, search }

/// The seat a grant was asked for, as far as the client knows it.
@Freezed(fromJson: false, toJson: false)
sealed class CaptureSeat with _$CaptureSeat {
  /// Asked in the click; the server has not answered yet.
  const factory CaptureSeat.pending() = PendingCaptureSeat;

  /// The player's own lobby game or challenge, waiting for an opponent.
  const factory CaptureSeat.waiting(String gameId) = WaitingCaptureSeat;

  /// A matchmaking search that is still looking.
  const factory CaptureSeat.searching() = SearchingCaptureSeat;

  /// A game the player sits at, about to start or being played.
  const factory CaptureSeat.seated(String gameId) = SeatedCaptureSeat;
}

/// The camera, microphone and screen one click obtained for a Full game.
///
/// The tracks are live and owned by whoever holds the grant until the game's
/// room publishes them: the screen cannot be asked for again without a fresh
/// click, so it is kept rather than released and re-opened.
///
/// The camera and the microphone are kept only for a game that starts at
/// once. A seat that waits — a lobby game, a challenge, a search — stops them
/// and holds the screen alone, so no camera light burns for the hour a creator
/// may wait; the game's room opens them again, and the browser remembers the
/// permission the click gave.
@Freezed(fromJson: false, toJson: false)
abstract class CaptureGrant with _$CaptureGrant {
  const factory CaptureGrant({
    /// Null once a waiting seat has stopped it, for the room to open again.
    LocalVideoTrack? camera,

    /// Null once a waiting seat has stopped it, for the room to open again.
    LocalAudioTrack? microphone,

    /// Null where this browser cannot share a whole screen; Full is then the
    /// camera and the microphone (spec decision 4).
    LocalVideoTrack? screen,
    @Default(CaptureSeat.pending()) CaptureSeat seat,

    /// The browser ended the screen share after it was granted.
    @Default(false) bool isScreenLost,
  }) = _CaptureGrant;

  const CaptureGrant._();

  /// What the seat declares to the server as `screenCapable`.
  bool get isScreenCapable => screen != null;

  /// Whether this grant belongs to the game [gameId] — its own table waiting
  /// for an opponent, or a seat at it.
  bool isHeldFor(String gameId) => switch (seat) {
    WaitingCaptureSeat(gameId: final id) ||
    SeatedCaptureSeat(gameId: final id) => id == gameId,
    PendingCaptureSeat() || SearchingCaptureSeat() => false,
  };
}

/// Why a grant was not given, every reason at once.
@Freezed(fromJson: false, toJson: false)
abstract class CaptureRefusal with _$CaptureRefusal {
  const factory CaptureRefusal({
    /// Each source the browser did not hand over.
    @Default(<CaptureSource>{}) Set<CaptureSource> missing,

    /// A tab or a window was picked instead of the entire screen.
    @Default(false) bool isWrongSurface,

    /// A grant already belongs to another seat.
    @Default(false) bool isTableHeld,
  }) = _CaptureRefusal;
}

/// What asking for a Full game's capture came to.
@Freezed(fromJson: false, toJson: false)
sealed class CaptureGrantOutcome with _$CaptureGrantOutcome {
  const factory CaptureGrantOutcome.granted(CaptureGrant grant) =
      CaptureGranted;

  const factory CaptureGrantOutcome.refused(CaptureRefusal refusal) =
      CaptureRefused;
}

/// What a press of Share again came to.
@Freezed(fromJson: false, toJson: false)
sealed class CaptureRestoreOutcome with _$CaptureRestoreOutcome {
  /// Every source a Full game requires of the player is live again.
  const factory CaptureRestoreOutcome.restored() = CaptureRestored;

  /// Asked, and [refusal] names what is still not live.
  const factory CaptureRestoreOutcome.refused(CaptureRefusal refusal) =
      CaptureRestoreRefused;

  /// Nothing was asked and nothing published: the game's room is not joined,
  /// or its first publish is still in flight. The press's user activation is
  /// spent all the same, so the screen comes back only with another press.
  const factory CaptureRestoreOutcome.notAsked() = CaptureRestoreNotAsked;
}
