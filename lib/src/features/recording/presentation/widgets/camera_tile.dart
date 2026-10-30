import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart' hide ConnectionState;
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// `vid` — one camera feed: video with a name badge and a mic indicator, or
/// the "hid video & sound", "keeps their video private" and waiting
/// fallbacks.
class CameraTile extends StatelessWidget {
  const CameraTile({
    super.key,
    required this.nickname,
    required this.isConnecting,
    this.participant,
    this.waiting = false,
    this.isPrivate = false,
    this.onTap,
  });

  final bool isConnecting;
  final String nickname;
  final Participant? participant;

  /// Whether this slot is holding for an opponent who hasn't joined the table
  /// yet — renders the dashed "Waiting for opponent" placeholder instead of a
  /// feed.
  final bool waiting;

  /// Whether the player keeps their video from spectators and this viewer is
  /// one: the tile says so instead of waiting on a feed that never comes.
  final bool isPrivate;

  /// Opens the player's media; without it the tile is not tappable. A slot
  /// still [waiting] never is, and nor is a [isPrivate] one, which has
  /// nothing to open.
  final VoidCallback? onTap;

  VideoTrack? get _track =>
      participant?.videoTrackPublications
              .where((publication) => publication.source == TrackSource.camera)
              .firstOrNull
              ?.track
          as VideoTrack?;

  bool get _micMuted =>
      participant?.audioTrackPublications.none(
        (publication) => !publication.muted,
      ) ??
      true;

  @override
  Widget build(BuildContext context) {
    if (waiting) {
      return const _WaitingTile();
    }

    final track = _track;
    final hasVideo = track != null && !track.muted;

    final tile = AspectRatio(
      aspectRatio: 16 / 11,
      child: Container(
        clipBehavior: .antiAlias,
        decoration: BoxDecoration(
          color: Palette.navyVideoTile,
          border: Border.all(color: Palette.lineStrong),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _SilhouetteBackdrop(nickname: nickname),
            if (isPrivate)
              const _PrivateOverlay()
            else if (hasVideo)
              VideoTrackRenderer(track)
            else if (!isConnecting && participant != null)
              _HiddenOverlay(nickname: nickname),
            if (!isPrivate &&
                !hasVideo &&
                (isConnecting || participant == null))
              const Positioned(
                right: 7,
                bottom: 7,
                child: SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Palette.inkDim,
                  ),
                ),
              ),
            if (nickname.isNotEmpty)
              Positioned(
                left: 7,
                top: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Palette.overlayBadge,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    nickname,
                    style: AppText.pill.copyWith(
                      fontSize: 10.5,
                      color: Palette.ink,
                    ),
                  ),
                ),
              ),
            Positioned(
              left: 7,
              bottom: 7,
              child: Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Palette.overlayBadge,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(
                  _micMuted ? Icons.mic_off_outlined : Icons.mic_none_outlined,
                  size: 14,
                  color: Palette.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (onTap == null || isPrivate) return tile;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(onTap: onTap, behavior: .opaque, child: tile),
    );
  }
}

/// The tile's resting state: a radial gradient tinted per player with a
/// person silhouette — the video feed renders on top of it once available.
class _SilhouetteBackdrop extends StatelessWidget {
  const _SilhouetteBackdrop({required this._nickname});

  final String _nickname;

  double get _hue {
    if (_nickname.isEmpty) {
      return 222;
    }

    final hash = _nickname.codeUnits.fold(
      0,
      (acc, unit) => (acc * 31 + unit) & 0x7fffffff,
    );

    return (hash % 360).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final hue = _hue;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -0.64),
          radius: 1.1,
          colors: [
            HSLColor.fromAHSL(1, hue, 0.35, 0.40).toColor(),
            HSLColor.fromAHSL(1, hue, 0.30, 0.14).toColor(),
          ],
          stops: const [0, 0.7],
        ),
      ),
      child: CustomPaint(painter: _SilhouettePainter()),
    );
  }
}

class _SilhouettePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Palette.ink.withValues(alpha: 0.16);
    final unit = size.height / 70;
    final centerX = size.width / 2;

    // Head.
    canvas.drawCircle(Offset(centerX, 34 * unit), 13 * unit, paint);

    // Shoulders: a half-disc rising from the bottom edge.
    canvas.drawArc(
      Rect.fromCircle(center: Offset(centerX, 70 * unit), radius: 22 * unit),
      3.14159,
      3.14159,
      true,
      paint,
    );
  }

  @override
  bool shouldRepaint(_SilhouettePainter oldDelegate) => false;
}

/// `vid-wait` — a slot held for an opponent who hasn't joined yet: a centered
/// spinner over a muted tile with a "Waiting for opponent" caption.
class _WaitingTile extends StatelessWidget {
  const _WaitingTile();

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 11,
      child: Container(
        clipBehavior: .antiAlias,
        decoration: BoxDecoration(
          color: Palette.navy1,
          border: Border.all(color: Palette.lineStrong),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          mainAxisAlignment: .center,
          spacing: 9,
          children: [
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Palette.yellow,
              ),
            ),
            Text(
              context.t.recording.videoPanel.waitingForOpponent,
              textAlign: .center,
              style: AppText.statusLabel.copyWith(color: Palette.inkDim),
            ),
          ],
        ),
      ),
    );
  }
}

/// `vid-off` — the participant disabled their camera.
class _HiddenOverlay extends StatelessWidget {
  const _HiddenOverlay({required this._nickname});

  final String _nickname;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.recording.videoPanel;

    return ColoredBox(
      color: Palette.overlayScrim,
      child: Column(
        mainAxisAlignment: .center,
        spacing: 4,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Palette.yellowFill08,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.visibility_off_outlined,
              size: 15,
              color: Palette.inkDim,
            ),
          ),
          Text(
            l10n.hidVideo(nickname: _nickname),
            textAlign: .center,
            style: AppText.label.copyWith(fontSize: 10, letterSpacing: 0),
          ),
          Text(
            l10n.cantSeeYou,
            textAlign: .center,
            style: AppText.statusLabel.copyWith(
              fontSize: 9,
              color: Palette.inkFaint,
            ),
          ),
        ],
      ),
    );
  }
}

/// A player who keeps their video from spectators, as a spectator sees their
/// tile: the camera is on, and the SFU will not hand it to this viewer.
class _PrivateOverlay extends StatelessWidget {
  const _PrivateOverlay();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Palette.overlayScrim,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Column(
          mainAxisAlignment: .center,
          spacing: 4,
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Palette.yellowFill08,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.lock_outline,
                size: 15,
                color: Palette.inkDim,
              ),
            ),
            Text(
              context.t.recording.videoPanel.keptPrivate,
              textAlign: .center,
              style: AppText.label.copyWith(fontSize: 10, letterSpacing: 0),
            ),
          ],
        ),
      ),
    );
  }
}
