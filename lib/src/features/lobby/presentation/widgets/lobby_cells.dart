import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/domain/entities/reputation.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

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

String _fmtWait(int s) {
  if (s < 60) {
    return '${s}s';
  }

  if (s < 3600) {
    return '${s ~/ 60}m ${(s % 60).toString().padLeft(2, '0')}s';
  }

  return '${s ~/ 3600}h ${((s % 3600) ~/ 60).toString().padLeft(2, '0')}m';
}

/// The creator's public reputation, as a tappable pill that opens a card
/// explaining the band.
///
/// This column used to show a fair-play score. There is no such number to show:
/// the fair-play engine's output is deliberately never public, so what a lobby
/// row can honestly carry is the 0–100 trust score every profile already shows.
/// A null [_reputation] means the row arrived without one (realtime frames from
/// an older backend) and renders as a muted dash rather than inventing a value.
class ReputationPill extends HookWidget {
  const ReputationPill({
    super.key,
    required this._reputation,
    this._isDense = false,
  });

  final int? _reputation;
  final bool _isDense;

  @override
  Widget build(BuildContext context) {
    // Hooks first, unconditionally: a row whose reputation arrives late flips
    // this from null to a score, and an early return above them would change
    // the hook count between builds.
    final controller = useMemoized(OverlayPortalController.new);
    final groupId = useMemoized(Object.new);
    final score = _reputation;

    if (score == null) {
      return _PillBody(score: null, color: Palette.inkFaint, isDense: _isDense);
    }

    final band = ReputationBand.of(score);

    return RawFlexDropDown(
      controller: controller,
      targetAnchor: Alignment.bottomLeft,
      offset: const Offset(0, 6),
      buttonBuilder: (context, onTap) => TapRegion(
        groupId: groupId,
        child: GestureDetector(
          onTap: onTap,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: _PillBody(
              score: score,
              color: band.color,
              isDense: _isDense,
            ),
          ),
        ),
      ),
      menuBuilder: (context, _) => TapRegion(
        groupId: groupId,
        onTapOutside: (_) => controller.hide(),
        child: _ReputationCard(score: score, band: band),
      ),
    );
  }
}

/// The pill itself, with no behaviour — shared by the tappable and the
/// unknown-score renders.
class _PillBody extends StatelessWidget {
  const _PillBody({
    required this.score,
    required this.color,
    required this.isDense,
  });

  final int? score;
  final Color color;
  final bool isDense;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isDense ? 7 : 9, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .16),
        borderRadius: const BorderRadius.all(Radius.circular(999)),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          Icon(Icons.shield_outlined, size: 12, color: color),
          const SizedBox(width: 6),
          Text(
            score == null ? '—' : '$score',
            style: AppText.captionStrong.copyWith(
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// The popover: the score, its band, and what that band means for the account.
class _ReputationCard extends StatelessWidget {
  const _ReputationCard({required this.score, required this.band});

  final int score;
  final ReputationBand band;

  @override
  Widget build(BuildContext context) {
    final rep = context.t.lobby.reputation;

    return Material(
      color: Colors.transparent,
      child: Container(
        width: 280,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Palette.navy2,
          borderRadius: AppRadii.brMd,
          border: Border.all(color: Palette.lineStrong),
          boxShadow: const [
            BoxShadow(
              color: Color(0x66000000),
              blurRadius: 18,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .start,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: band.color, shape: .circle),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    rep.heading(score: score, band: band.label(context)),
                    style: AppText.bodyStrong,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              band.perks(context),
              style: AppText.caption.copyWith(height: 1.45),
            ),
            const SizedBox(height: 10),
            Text(
              rep.footnote,
              style: AppText.captionFaint.copyWith(height: 1.4),
            ),
          ],
        ),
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
          _fmtWait(_wait),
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
  });

  final String _label;
  final bool _active;
  final VoidCallback? _onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = _active || _onTap != null;

    return GestureDetector(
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
    );
  }
}
