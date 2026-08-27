import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/user/integration/navigation.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/game_mode.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/recent_game.dart';

/// The stacked two-player block of a game row: my line above the opponent's,
/// each with a side glyph, name, rating (+ delta) and score.
class GamePlayers extends StatelessWidget {
  const GamePlayers({
    super.key,
    required this.game,
    required this.me,
    required this.myRating,
  });

  final RecentGame game;
  final String me;
  final int? myRating;

  @override
  Widget build(BuildContext context) {
    final hasDelta = game.ratingDelta != 0 && game.kind != .casual;

    return Column(
      mainAxisSize: .min,
      children: [
        _PlayerLine(
          isWhite: game.isWhite,
          name: me,
          isMe: true,
          rating: myRating,
          delta: hasDelta ? game.ratingDelta : null,
          score: _score(game.result, isMe: true),
        ),
        const SizedBox(height: 5),
        _PlayerLine(
          isWhite: !game.isWhite,
          name: game.opponent,
          isMe: false,
          rating: game.opponentRating,
          delta: hasDelta ? -game.ratingDelta : null,
          score: _score(game.result, isMe: false),
          onTap: () => openUserProfile(context, game.opponent),
        ),
      ],
    );
  }

  static String _score(GameResult result, {required bool isMe}) {
    return switch (result) {
      .draw => '½',
      .win => isMe ? '1' : '0',
      .loss => isMe ? '0' : '1',
    };
  }
}

class _PlayerLine extends StatelessWidget {
  const _PlayerLine({
    required this.isWhite,
    required this.name,
    required this.isMe,
    required this.rating,
    required this.delta,
    required this.score,
    this.onTap,
  });

  final bool isWhite;
  final String name;
  final bool isMe;
  final int? rating;
  final int? delta;
  final String score;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final nameText = Text(
      name,
      overflow: .ellipsis,
      style: AppText.bodyStrong.copyWith(
        color: isMe ? Palette.ink : Palette.inkDim,
      ),
    );

    return Row(
      children: [
        _SideDot(isWhite: isWhite),
        const SizedBox(width: 8),
        Expanded(
          child: onTap == null
              ? nameText
              : GestureDetector(
                  onTap: onTap,
                  behavior: .opaque,
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: nameText,
                  ),
                ),
        ),
        if (rating != null) ...[
          const SizedBox(width: 7),
          Text('$rating', style: AppText.captionStrong),
        ],
        if (delta != null) ...[
          const SizedBox(width: 4),
          Text(
            delta! > 0 ? '+$delta' : '$delta',
            style: AppText.bodyStrong.copyWith(
              fontSize: 11.5,
              color: delta! > 0 ? Palette.green : Palette.red,
            ),
          ),
        ],
        const SizedBox(width: 8),
        SizedBox(
          width: 14,
          child: Text(
            score,
            textAlign: .center,
            style: AppText.bodyStrong.copyWith(
              fontWeight: FontWeight.w900,
              color: score == '1'
                  ? Palette.green
                  : score == '0'
                  ? Palette.red
                  : Palette.inkDim,
            ),
          ),
        ),
      ],
    );
  }
}

/// A small two-tone disc marking which side a player had — cream for White,
/// deep navy for Black, with a hairline so both read on the dark row.
class _SideDot extends StatelessWidget {
  const _SideDot({required this.isWhite});

  final bool isWhite;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 11,
      height: 11,
      decoration: BoxDecoration(
        color: isWhite ? Palette.pieceWhite : Palette.pieceBlack,
        shape: .circle,
        border: Border.all(color: Palette.lineStrong),
      ),
    );
  }
}

/// The win/draw/loss result sentence (`White is victorious`, etc.).
class GameResultText extends StatelessWidget {
  const GameResultText({super.key, required this.game});

  final RecentGame game;

  @override
  Widget build(BuildContext context) {
    final (text, color) = switch (game.result) {
      .draw => (context.t.user.profile.result.draw, Palette.inkDim),
      .win => (
        game.isWhite
            ? context.t.user.profile.result.whiteWins
            : context.t.user.profile.result.blackWins,
        Palette.green,
      ),
      .loss => (
        game.isWhite
            ? context.t.user.profile.result.blackWins
            : context.t.user.profile.result.whiteWins,
        Palette.red,
      ),
    };

    return Text(
      text,
      style: AppText.captionStrong.copyWith(
        fontSize: 13.5,
        height: 1.3,
        color: color,
      ),
    );
  }
}

/// The signed money figure for a game (`+$17`, `−$10`, `—`).
class GameMoney extends StatelessWidget {
  const GameMoney({super.key, required this.amount, this.align = .right});

  final double amount;
  final TextAlign align;

  @override
  Widget build(BuildContext context) {
    final (text, color) = amount > 0
        ? ('+\$${_fmt(amount)}', Palette.green)
        : amount < 0
        ? ('−\$${_fmt(amount.abs())}', Palette.red)
        : ('—', Palette.inkDim);

    return Text(
      text,
      textAlign: align,
      style: AppText.bodyStrong.copyWith(fontSize: 14.5, color: color),
    );
  }

  static String _fmt(double v) =>
      v == v.roundToDouble() ? '${v.toInt()}' : v.toStringAsFixed(2);
}

/// Returns a Material icon standing in for a game-mode glyph.
IconData gameModeIcon(String name) => switch (name) {
  allModeKey => Icons.dashboard_rounded,
  'Ultrabullet' => Icons.bolt,
  'Bullet' => Icons.flash_on,
  'Blitz' => Icons.electric_bolt,
  'Rapid' => Icons.timer_outlined,
  'Classic' => Icons.hourglass_empty,
  'Crazyhouse' => Icons.casino_outlined,
  'Chess960' => Icons.shuffle,
  'King of the Hill' => Icons.terrain,
  'Three-check' => Icons.done_all,
  'Antichess' => Icons.swap_horiz,
  'Atomic' => Icons.brightness_high,
  'Horde' => Icons.groups,
  'Racing Kings' => Icons.flag,
  _ => Icons.grid_view_rounded,
};
