import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_variant.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';

const _modeDot = {
  GameVariant.classic: Palette.yellow,
  GameVariant.crazyHouse: Palette.blue,
  GameVariant.chess960: Palette.blue,
  GameVariant.kingOfTheHill: Palette.green,
  GameVariant.threeCheck: Palette.green,
  GameVariant.atomic: Palette.red,
};

Color _waitColor(int s) => s >= 1800
    ? const Color(0xFFFF8D77)
    : s >= 300
    ? Palette.yellow
    : Palette.green;

({Color bg, Color fg}) _fairTone(int x) => x >= 8
    ? (bg: Palette.greenFill16, fg: Palette.green)
    : x >= 5
    ? (bg: Palette.yellowFill16, fg: Palette.yellow)
    : (bg: Palette.redFill16, fg: const Color(0xFFFF8D77));

String _fmtWait(int s) {
  if (s < 60) {
    return '${s}s';
  }

  if (s < 3600) {
    return '${s ~/ 60}m ${(s % 60).toString().padLeft(2, '0')}s';
  }

  return '${s ~/ 3600}h ${((s % 3600) ~/ 60).toString().padLeft(2, '0')}m';
}

/// The pulsing "live" dot next to the lobby title.
class GreenDot extends StatelessWidget {
  const GreenDot({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: const BoxDecoration(
        color: Palette.green,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: Color(0x2E38CC5D), blurRadius: 0, spreadRadius: 4),
        ],
      ),
    );
  }
}

/// Fair-play score pill (`x/10`) with an optional flag count badge.
class FairPill extends StatelessWidget {
  const FairPill({super.key, required this.fair, this.flags = 0});

  final int fair;
  final int flags;

  @override
  Widget build(BuildContext context) {
    final tone = _fairTone(fair);

    return Row(
      mainAxisSize: .min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          decoration: BoxDecoration(
            color: tone.bg,
            borderRadius: const BorderRadius.all(Radius.circular(999)),
          ),
          child: Row(
            mainAxisSize: .min,
            children: [
              Icon(Icons.shield_outlined, size: 12, color: tone.fg),
              const SizedBox(width: 6),
              Text(
                '$fair/10',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: tone.fg,
                ),
              ),
            ],
          ),
        ),
        if (flags > 0) ...[
          const SizedBox(width: 4),
          Container(
            constraints: const BoxConstraints(minWidth: 16),
            height: 16,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: const BoxDecoration(
              color: Color(0xFFFF5A3C),
              borderRadius: BorderRadius.all(Radius.circular(999)),
            ),
            child: Text(
              '$flags',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Variant glyph + localized name + time control.
class ModeCell extends StatelessWidget {
  const ModeCell({super.key, required this.mode, required this.tc});

  final GameVariant mode;
  final String tc;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      children: [
        Icon(
          Icons.grid_view_rounded,
          size: 17,
          color: _modeDot[mode] ?? Palette.yellow,
        ),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            mode.label(context),
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Palette.ink,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(tc, style: AppText.captionMedium),
      ],
    );
  }
}

/// Coloured waiting-time indicator (green → yellow → red as it grows).
class WaitCell extends StatelessWidget {
  const WaitCell({super.key, required this.wait});

  final int wait;

  @override
  Widget build(BuildContext context) {
    final color = _waitColor(wait);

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
          _fmtWait(wait),
          style: AppText.captionStrong.copyWith(color: color),
        ),
      ],
    );
  }
}

/// "REC" badge when the game records video, or a muted "off" label.
class VideoCell extends StatelessWidget {
  const VideoCell({super.key, required this.rec});

  final bool rec;

  @override
  Widget build(BuildContext context) {
    if (!rec) {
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
              color: Color(0xFFFF8D77),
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
    required this.name,
    required this.online,
    this.size = 32,
  });

  final String name;
  final bool online;
  final double size;

  static const _pieces = ['♟', '♞', '♝', '♜', '♛', '♚'];

  @override
  Widget build(BuildContext context) {
    var h = 0;

    for (final c in name.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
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
            child: Text(
              _pieces[h % _pieces.length],
              style: TextStyle(fontSize: size * 0.6, color: Palette.yellow),
            ),
          ),
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: 11,
              height: 11,
              decoration: BoxDecoration(
                color: online ? Palette.green : Palette.inkFaint,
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
  const JoinButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GoldButton(
      onPressed: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
      child: Text(context.t.lobby.board.join),
    );
  }
}

/// A single pagination control (arrow or page number).
class PagerButton extends StatelessWidget {
  const PagerButton({
    super.key,
    required this.label,
    required this.active,
    this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = active || onTap != null;

    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: enabled ? 1 : .4,
        child: Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? Palette.yellowFill16 : Palette.navy3,
            borderRadius: AppRadii.brSm,
            border: Border.all(
              color: active ? Palette.lineStrong : Palette.line,
            ),
          ),
          child: Text(
            label,
            style: AppText.bodyStrong.copyWith(
              color: active ? Palette.yellow : Palette.inkDim,
            ),
          ),
        ),
      ),
    );
  }
}
