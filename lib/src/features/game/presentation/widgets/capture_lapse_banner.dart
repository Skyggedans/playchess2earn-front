import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/features/game/application/game_connection.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/game_deadline.dart';
import 'package:playchess2earn/src/features/recording/integration/providers.dart';
import 'package:playchess2earn/src/features/recording/integration/widgets.dart';

/// How long past a capture deadline the frame that carried it still speaks of
/// this lapse. The realtime sweep settles a lapse within the second, and a
/// rematch round is not sent a fresh presence frame, so a deadline gone longer
/// than this is a leftover of a lapse already settled — never a countdown, and
/// never "settling" over the next round.
const _settledAfter = Duration(seconds: 10);

/// [deadline], unless it passed more than [_settledAfter] before [now].
DateTime? _liveDeadline(DateTime? deadline, DateTime now) =>
    deadline != null && now.difference(deadline) <= _settledAfter
    ? deadline
    : null;

/// Whether [gameState] is a Full game under way, outside a tournament, that
/// this viewer plays — the only board a capture lapse is shown on
/// (GR-PRES-17). An Off game captures nothing and has no room, and a
/// spectator has nothing to restore.
///
/// An arena game is recorded too, but its player held no seating grant, so
/// its room publishes the camera and the microphone alone: the screen would
/// read missing on every desktop, under a 30-second threat the server never
/// carries out, since it runs no lapse there.
bool _isPlayingFullGame(GameState gameState) =>
    !gameState.isSpectator &&
    gameState.lobbyGame?.recordable == true &&
    gameState.lobbyGame?.type != .tournament &&
    (gameState.status?.isLive ?? false);

/// The red "Restore your screen sharing" banner of a Full game (GR-PRES-17),
/// for the player whose camera, microphone or screen is not on the air.
///
/// The server decides a lapse, never this client: the countdown runs only to
/// the deadline the presence frame carries for this player's side, and reads
/// "settling" once it has passed. What this client sees itself not sharing
/// only brings the banner up sooner, without a countdown — after a reload, or
/// in a rematch round's new room, nothing is held and the room publishes the
/// camera and the microphone alone, so the screen would otherwise be found
/// missing only by the server's own 30 seconds.
///
/// Share again re-asks in its click. Hidden while this player's own connection
/// is down: the connection-lost cover speaks then, and the presence it would
/// read is stale.
class CaptureLapseBanner extends HookConsumerWidget {
  const CaptureLapseBanner({super.key, required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameState = ref.watch(gameStateFeedProvider(_gameId)).value;
    final presence = ref.watch(gamePresenceFeedProvider(_gameId)).value;
    final ownSide = gameState?.ownSide;
    final now = useNow(const Duration(milliseconds: 500));

    if (gameState == null ||
        ownSide == null ||
        !_isPlayingFullGame(gameState)) {
      return const SizedBox.shrink();
    }

    // Asked only now: what is missing is read from the game's room, which an
    // Off game, a spectator or a game not under way must never open.
    final missing = ref.watch(missingCaptureProvider(_gameId));
    final deadline = _liveDeadline(presence?.captureDeadline(ownSide), now);

    // The socket's state is asked for last, once there is something to say:
    // a banner with nothing to show has no reason to follow it.
    if ((deadline == null && missing.isEmpty) ||
        !ref.watch(gameConnectionProvider(_gameId)).isOnline) {
      return const SizedBox.shrink();
    }

    final l10n = context.t.game.connection.captureLapse;
    final isScreenCapable = ref.watch(isScreenCaptureSupportedProvider);

    final message = switch (deadline?.difference(now)) {
      null => isScreenCapable ? l10n.notShared : l10n.notSharedNoScreen,
      Duration(isNegative: true) => l10n.settling,
      final Duration left =>
        isScreenCapable
            ? l10n.countdown(time: formatCountdown(left))
            : l10n.countdownNoScreen(time: formatCountdown(left)),
    };

    return _CaptureBanner(
      fill: Palette.redFill16,
      border: Palette.redBorder,
      accent: Palette.red,
      title: l10n.title,
      message: message,
      action: RestoreCaptureButton(gameId: _gameId),
    );
  }
}

/// The opponent's side of a capture lapse (GR-PRES-17): "Your opponent's
/// recording stopped", counting down to the deadline the presence frame
/// carries for their side, then "settling" once it has passed.
///
/// Nothing to press: the server settles the lapse on its own, and there is no
/// claim for a capture as there is for a dropped connection. Hidden while the
/// opponent is offline — the offline strip speaks then, and the server runs
/// no capture deadline over a disconnect window — and while this player's own
/// connection is down.
class OpponentCaptureBanner extends HookConsumerWidget {
  const OpponentCaptureBanner({super.key, required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameState = ref.watch(gameStateFeedProvider(_gameId)).value;
    final presence = ref.watch(gamePresenceFeedProvider(_gameId)).value;
    final ownSide = gameState?.ownSide;
    final now = useNow(const Duration(milliseconds: 500));

    if (gameState == null ||
        presence == null ||
        ownSide == null ||
        !_isPlayingFullGame(gameState) ||
        !presence.isOnline(ownSide.opposite)) {
      return const SizedBox.shrink();
    }

    final deadline = _liveDeadline(
      presence.captureDeadline(ownSide.opposite),
      now,
    );

    // The socket's state last, once there is something to say, as above.
    if (deadline == null ||
        !ref.watch(gameConnectionProvider(_gameId)).isOnline) {
      return const SizedBox.shrink();
    }

    final l10n = context.t.game.connection.captureLapse;
    final left = deadline.difference(now);

    return _CaptureBanner(
      fill: Palette.navy2,
      border: Palette.line,
      accent: Palette.yellow,
      title: l10n.opponentTitle,
      message: left.isNegative
          ? l10n.opponentSettling
          : l10n.opponentCountdown(time: formatCountdown(left)),
    );
  }
}

/// A capture banner's card: the stopped-camera glyph in [accent], the
/// [title] over the [message], and the [action] under them, where a phone's
/// narrow bar still leaves the sentence its width.
///
/// Its own top spacing, as the other notices under the info bar have: it is
/// absent most of the time, and a gap from the parent would leave a hole
/// above the board.
class _CaptureBanner extends StatelessWidget {
  const _CaptureBanner({
    required this._fill,
    required this._border,
    required this._accent,
    required this._title,
    required this._message,
    this._action,
  });

  final Color _fill;
  final Color _border;
  final Color _accent;
  final String _title;
  final String _message;
  final Widget? _action;

  @override
  Widget build(BuildContext context) {
    final action = _action;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.gap),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _fill,
          borderRadius: AppRadii.brLg,
          border: Border.all(color: _border),
        ),
        child: Row(
          crossAxisAlignment: .start,
          spacing: 14,
          children: [
            Icon(Icons.videocam_off_outlined, size: 18, color: _accent),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                spacing: 4,
                children: [
                  Text(_title, style: AppText.bodyBold),
                  Text(_message, style: AppText.bodyDim),
                  if (action != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: action,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
