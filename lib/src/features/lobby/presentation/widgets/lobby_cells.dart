import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

const _modeDot = {
  GameVariant.classic: Palette.yellow,
  GameVariant.crazyHouse: Palette.blue,
  GameVariant.chess960: Palette.blue,
  GameVariant.kingOfTheHill: Palette.green,
  GameVariant.threeCheck: Palette.green,
  GameVariant.atomic: Palette.red,
};

Color _waitColor(int s) => s >= 1800
    ? Palette.redSoft
    : s >= 300
    ? Palette.yellow
    : Palette.green;

/// An elapsed span, the way the lobby writes one: `43s`, `8m 43s`, `2h 07m`.
///
/// Shared with the presence label and the your-game strip, so a waiting column
/// and a "seen N ago" cannot round the same duration two different ways.
String fmtWait(int s) {
  if (s < 60) {
    return '${s}s';
  }

  if (s < 3600) {
    return '${s ~/ 60}m ${(s % 60).toString().padLeft(2, '0')}s';
  }

  return '${s ~/ 3600}h ${((s % 3600) ~/ 60).toString().padLeft(2, '0')}m';
}

/// Whether the creator is at the board, and if not, how long ago they were.
///
/// Three states, not two: present, away with a stamp, and away with none. The
/// last is what an older frame or a never-connected account produces, and it
/// degrades to the plain "offline" the row has always shown rather than to a
/// blank or an invented duration.
class PresenceLabel extends StatelessWidget {
  const PresenceLabel({
    super.key,
    required this._isOnline,
    required this._lastSeen,
    required this._now,
  });

  final bool _isOnline;
  final DateTime? _lastSeen;
  final DateTime _now;

  @override
  Widget build(BuildContext context) {
    final board = context.t.lobby.board;
    final lastSeen = _lastSeen;

    final label = switch ((_isOnline, lastSeen)) {
      (true, _) => board.online,
      (false, null) => board.offline,
      (false, final at?) => board.lastSeen(
        ago: fmtWait(_now.difference(at).inSeconds.clamp(0, 1 << 30)),
      ),
    };

    return Text(
      label,
      overflow: TextOverflow.ellipsis,
      style: AppText.statusLabel.copyWith(
        color: _isOnline ? Palette.green : Palette.inkFaint,
      ),
    );
  }
}

/// Variant glyph + localized name + time control.
class ModeCell extends StatelessWidget {
  const ModeCell({super.key, required this._mode, required this._tc});

  final GameVariant _mode;
  final String _tc;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      children: [
        Icon(
          Icons.grid_view_rounded,
          size: 17,
          color: _modeDot[_mode] ?? Palette.yellow,
        ),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            _mode.label(context),
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Palette.ink,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(_tc, style: AppText.captionMedium),
      ],
    );
  }
}

/// Coloured waiting-time indicator (green → yellow → red as it grows).
class WaitCell extends StatelessWidget {
  const WaitCell({super.key, required this._wait});

  final int _wait;

  @override
  Widget build(BuildContext context) {
    final color = _waitColor(_wait);

    return Row(
      mainAxisSize: .min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 7),
        Text(
          fmtWait(_wait),
          style: AppText.captionStrong.copyWith(color: color),
        ),
      ],
    );
  }
}

/// "REC" badge when the game records video, or a muted "off" label.
class VideoCell extends StatelessWidget {
  const VideoCell({super.key, required this._rec});

  final bool _rec;

  @override
  Widget build(BuildContext context) {
    if (!_rec) {
      return const Text(
        '— off',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: Palette.inkFaint,
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Palette.redFill16,
        borderRadius: const BorderRadius.all(Radius.circular(8)),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          const SizedBox(
            width: 7,
            height: 7,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0xFFFF5A3C),
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 5),
          Text(
            context.t.lobby.board.rec,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: Palette.redSoft,
            ),
          ),
        ],
      ),
    );
  }
}

/// Deterministic chess-piece avatar with an online/offline presence dot.
class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({
    super.key,
    required this._name,
    required this._isOnline,
    this._size = 32,
  });

  final String _name;
  final bool _isOnline;
  final double _size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _size,
      height: _size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: _size,
            height: _size,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Palette.navy3, Palette.navy2],
              ),
              borderRadius: const BorderRadius.all(Radius.circular(9)),
              border: Border.all(color: Palette.lineStrong),
            ),
            alignment: Alignment.center,
            child: PieceMark.forSeed(seed: _name, size: _size * 0.6),
          ),
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: 11,
              height: 11,
              decoration: BoxDecoration(
                color: _isOnline ? Palette.green : Palette.inkFaint,
                shape: BoxShape.circle,
                border: Border.all(color: Palette.navy2, width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The gold "Join" action for an open game.
class JoinButton extends StatelessWidget {
  const JoinButton({super.key, required this._onTap});

  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    return GoldButton(
      onPressed: _onTap,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
      child: Text(context.t.lobby.board.join),
    );
  }
}

/// A single pagination control (arrow or page number).
class PagerButton extends StatelessWidget {
  const PagerButton({
    super.key,
    required this._label,
    required this._active,
    this._onTap,
    this._semanticLabel,
  });

  final String _label;
  final bool _active;
  final VoidCallback? _onTap;

  /// What the arrows are called out loud — '‹' reads as nothing useful.
  final String? _semanticLabel;

  @override
  Widget build(BuildContext context) {
    final enabled = _active || _onTap != null;

    return Semantics(
      label: _semanticLabel,
      button: true,
      child: GestureDetector(
        onTap: _onTap,
        child: Opacity(
          opacity: enabled ? 1 : .4,
          child: Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _active ? Palette.yellowFill16 : Palette.navy3,
              borderRadius: AppRadii.brSm,
              border: Border.all(
                color: _active ? Palette.lineStrong : Palette.line,
              ),
            ),
            child: Text(
              _label,
              style: AppText.bodyStrong.copyWith(
                color: _active ? Palette.yellow : Palette.inkDim,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
