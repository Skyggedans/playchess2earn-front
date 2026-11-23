import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

Color _waitColor(int s) => s >= 1800
    ? Palette.redSoft
    : s >= 300
    ? Palette.yellow
    : Palette.green;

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

/// The line under a player's name: whether they are at the board, and the
/// [PromotedMark] when the row's place was paid for.
class PresenceLine extends StatelessWidget {
  const PresenceLine({
    super.key,
    required this._isOnline,
    required this._lastSeen,
    required this._now,
    required this._isPromoted,
  });

  final bool _isOnline;
  final DateTime? _lastSeen;
  final DateTime _now;
  final bool _isPromoted;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      children: [
        Flexible(
          child: PresenceLabel(
            isOnline: _isOnline,
            lastSeen: _lastSeen,
            now: _now,
          ),
        ),
        if (_isPromoted) ...[const SizedBox(width: 8), const PromotedMark()],
      ],
    );
  }
}

/// Says a row sits where it does because its creator paid to move it there —
/// the order alone said so before, to nobody but the creator.
///
/// No amount: the bid is the creator's business, and printing it tells the
/// next bidder exactly what to clear.
class PromotedMark extends StatelessWidget {
  const PromotedMark({super.key});

  @override
  Widget build(BuildContext context) {
    final board = context.t.lobby.board;

    return Tooltip(
      message: board.promotedHint,
      child: Row(
        mainAxisSize: .min,
        children: [
          const Icon(Icons.bolt, size: 12, color: Palette.yellow),
          const SizedBox(width: 2),
          Text(
            board.promoted,
            style: AppText.statusLabel.copyWith(color: Palette.yellow),
          ),
        ],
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
        GameVariantIcon(variant: _mode, size: 17, color: _mode.color),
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

    // The chip is the row's only word about recording, so it says what that
    // means to whoever joins (EG-730).
    return Tooltip(
      message: context.t.lobby.board.recHint,
      child: Container(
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
          PositionedDirectional(
            end: -2,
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

/// The "Boost" action on your own game — the twin of [JoinButton], and the
/// only thing your row offers where every other row offers Join.
///
/// [isDense] is the in-row form: the strip above the table has space for the
/// full button, a table cell does not.
class BoostButton extends StatelessWidget {
  const BoostButton({
    super.key,
    required this._isOpen,
    required this._onTap,
    this._isDense = false,
  });

  final bool _isOpen;
  final VoidCallback _onTap;
  final bool _isDense;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: _isDense ? 12 : 16,
          vertical: _isDense ? 7 : 9,
        ),
        decoration: BoxDecoration(
          gradient: _isOpen ? null : primaryGradient,
          color: _isOpen ? Palette.navy4 : null,
          borderRadius: const BorderRadius.all(Radius.circular(11)),
          border: Border.all(
            color: _isOpen ? Palette.lineStrong : Colors.transparent,
          ),
        ),
        child: DefaultTextStyle.merge(
          style: AppText.captionStrong.copyWith(
            color: _isOpen ? Palette.yellow : Palette.onPrimary,
          ),
          child: IconTheme.merge(
            data: IconThemeData(
              size: _isDense ? 14 : 15,
              color: _isOpen ? Palette.yellow : Palette.onPrimary,
            ),
            child: Row(
              mainAxisSize: .min,
              // Centred when a phone strip stretches it to the full width.
              mainAxisAlignment: .center,
              children: [
                const Icon(Icons.bolt),
                const SizedBox(width: 6),
                Text(context.t.lobby.lobbyGrid.boost),
              ],
            ),
          ),
        ),
      ),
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
