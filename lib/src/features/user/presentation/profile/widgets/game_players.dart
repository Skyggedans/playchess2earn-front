import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/domain/enums/profile_game_conclusion_reason.dart';
import 'package:playchess2earn/src/features/user/integration/navigation.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/game_mode.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/recent_game.dart';

/// The who-and-what block of a game row (EG-814): the opponent — the profile
/// owner is whose page this is, so their name is not repeated on every row —
/// with the colour the owner had, the opponent's title and rating, and the
/// mode spelled out under them (`Blitz 3+0 · 34 moves`).
///
/// Over them, the small tags: which round of a match a row is, a match folded
/// into one row and its toggle, and "Annulled" when [hasResultColumn] is false
/// and nothing else on the row would say so. A row with no date column of its
/// own puts the date on the mode line ([hasDateColumn]).
class GamePlayers extends StatelessWidget {
  const GamePlayers({
    super.key,
    required this.game,
    this.hasResultColumn = true,
    this.hasDateColumn = true,
    this.isExpanded = false,
    this.onToggle,
  });

  final RecentGame game;
  final bool hasResultColumn;
  final bool hasDateColumn;

  /// Whether a match row's rounds are showing, and what flips that.
  final bool isExpanded;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final isAnnulledShown = game.result == .annulled && !hasResultColumn;
    final hasTags = game.round != null || game.match != null || isAnnulledShown;

    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        if (hasTags) ...[
          _RowTags(
            round: game.round,
            match: game.match,
            isScoreShown: !hasResultColumn,
            isAnnulled: isAnnulledShown,
            isExpanded: isExpanded,
            onToggle: onToggle,
          ),
          const SizedBox(height: 4),
        ],
        _OpponentLine(game: game),
        const SizedBox(height: 3),
        _ModeLine(game: game, isDateShown: !hasDateColumn),
      ],
    );
  }
}

/// The small labels over a row's opponent: which round of a match it is
/// (`Round 2`), the match a row folds (`Match · 3 rounds`, with its toggle and,
/// where the row has no Result column, its score), and that the round was
/// annulled when nothing else on the row says so.
class _RowTags extends StatelessWidget {
  const _RowTags({
    required this.round,
    required this.match,
    required this.isScoreShown,
    required this.isAnnulled,
    required this.isExpanded,
    required this.onToggle,
  });

  final int? round;
  final MatchSummary? match;
  final bool isScoreShown;
  final bool isAnnulled;
  final bool isExpanded;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile;
    final style = AppText.statusLabel.copyWith(color: Palette.inkDim);

    return Wrap(
      spacing: 8,
      crossAxisAlignment: .center,
      children: [
        if (round case final round?)
          Text(t.games.round(n: round), style: style),
        if (match case final match?) ...[
          Text(t.games.matchRounds(n: match.rounds), style: style),
          if (isScoreShown)
            Text(match.score, style: style.copyWith(color: Palette.ink)),
          Tooltip(
            message: isExpanded ? t.games.hideRounds : t.games.showRounds,
            child: InkResponse(
              onTap: onToggle,
              radius: 14,
              child: Icon(
                isExpanded ? Icons.expand_less : Icons.expand_more,
                size: 18,
                color: Palette.inkDim,
              ),
            ),
          ),
        ],
        if (isAnnulled) Text(t.result.annulled, style: style),
      ],
    );
  }
}

class _OpponentLine extends StatelessWidget {
  const _OpponentLine({required this.game});

  final RecentGame game;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.games;

    return Row(
      children: [
        Tooltip(
          message: game.isWhite ? t.playedWhite : t.playedBlack,
          child: _SideDot(isWhite: game.isWhite),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: GestureDetector(
            onTap: () => openUserProfile(context, game.opponent),
            behavior: .opaque,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: Text(
                game.opponent,
                overflow: .ellipsis,
                maxLines: 1,
                style: AppText.bodyStrong,
              ),
            ),
          ),
        ),
        if (game.opponentTitle case final title?) ...[
          const SizedBox(width: 6),
          TitleBadge(title),
        ],
        if (game.opponentRating case final rating?) ...[
          const SizedBox(width: 7),
          Text('$rating', style: AppText.captionStrong),
        ],
      ],
    );
  }
}

/// `Blitz 3+0 · 34 moves`, and the date after it on a row with no date column.
class _ModeLine extends StatelessWidget {
  const _ModeLine({required this.game, required this.isDateShown});

  final RecentGame game;
  final bool isDateShown;

  @override
  Widget build(BuildContext context) {
    final style = AppText.caption.copyWith(fontSize: 12);

    final moves = game.moveCount > 0
        ? ' · ${context.t.user.profile.games.moves(n: game.moveCount)}'
        : '';

    return Row(
      children: [
        Flexible(
          child: Text(
            '${gameModeLabel(context, game)}$moves',
            overflow: .ellipsis,
            maxLines: 1,
            style: style,
          ),
        ),
        if (isDateShown) ...[
          Text(' · ', style: style),
          GameDate(at: game.playedAt, style: style),
        ],
      ],
    );
  }
}

/// The mode in words: the speed bucket for standard chess, the variant
/// otherwise, then the clock — `Blitz 3+0`, `Antichess 3+0`.
String gameModeLabel(BuildContext context, RecentGame game) {
  final mode = context.t.user.profile.modes[game.mode] ?? game.mode;

  return '$mode ${game.timeControl}';
}

/// A small two-tone disc marking which side the profile owner had — cream for
/// White, deep navy for Black, with a hairline so both read on the dark row.
class _SideDot extends StatelessWidget {
  const _SideDot({required this.isWhite});

  final bool isWhite;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: isWhite ? Palette.pieceWhite : Palette.pieceBlack,
        shape: .circle,
        border: Border.all(color: Palette.lineStrong),
      ),
    );
  }
}

/// The owner's result as a pill — WIN green, LOSS red, DRAW grey (EG-814) —
/// whoever is reading the profile: it is always the profile owner's game.
class GameResultBadge extends StatelessWidget {
  const GameResultBadge({super.key, required this.result});

  final GameResult result;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.games.badge;

    final (label, fill, ink) = switch (result) {
      .win => (t.win, Palette.greenFill16, Palette.green),
      .loss => (t.loss, Palette.redFill16, Palette.red),
      .draw => (t.draw, Palette.navy3, Palette.inkDim),
      .annulled => (t.annulled, Palette.navy3, Palette.inkFaint),
    };

    return Container(
      width: 50,
      padding: const EdgeInsets.symmetric(vertical: 4),
      alignment: .center,
      decoration: BoxDecoration(color: fill, borderRadius: AppRadii.brSm),
      child: Text(
        label.toUpperCase(),
        maxLines: 1,
        overflow: .clip,
        style: AppText.label.copyWith(fontSize: 10.5, color: ink),
      ),
    );
  }
}

/// How the round ended (`Checkmate`, `Draw by agreement`), coloured by the
/// owner's result; a folded match's score; or, for a round the server kept no
/// reason for, the board's winner as it always said (`White is victorious`).
/// `Annulled` for a round a fair-play verdict took the result away from.
class GameResultText extends StatelessWidget {
  const GameResultText({super.key, required this.game});

  final RecentGame game;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile;

    final color = switch (game.result) {
      .win => Palette.green,
      .loss => Palette.red,
      .draw || .annulled => Palette.inkDim,
    };

    final text = switch ((game.result, game.match, game.conclusion)) {
      (.annulled, _, _) => t.result.annulled,
      (_, final match?, _) => match.score,
      (_, _, final reason?) => gameEndingLabel(context, reason),
      (.draw, _, _) => t.result.draw,
      (.win, _, _) => game.isWhite ? t.result.whiteWins : t.result.blackWins,
      (.loss, _, _) => game.isWhite ? t.result.blackWins : t.result.whiteWins,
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

/// The rule that ended a round, in words.
String gameEndingLabel(
  BuildContext context,
  ProfileGameConclusionReason reason,
) {
  final t = context.t.user.profile.games.ending;

  return switch (reason) {
    .checkmate => t.checkmate,
    .resignation => t.resignation,
    .timeout => t.timeout,
    .disconnect => t.disconnect,
    .agreement => t.agreement,
    .stalemate => t.stalemate,
    .fiftyMove => t.fiftyMove,
    .insufficientMaterial => t.insufficientMaterial,
    .aborted => t.aborted,
    .noFirstMove => t.noFirstMove,
    .timeoutInsufficientMaterial => t.timeoutInsufficientMaterial,
    .captureLost => t.captureLost,
  };
}

/// What the stake did (`+$9.50`, `−$5.00`), or `Free` for a game played for
/// nothing — and, under it, the rating change of a rated game (`+60`, `−12`).
class GameMoney extends StatelessWidget {
  const GameMoney({super.key, required this.game, this.align = .end});

  final RecentGame game;
  final CrossAxisAlignment align;

  @override
  Widget build(BuildContext context) {
    final amount = game.money;
    final delta = game.ratingDelta;
    final hasDelta = delta != 0 && game.kind != .casual;

    final (text, color) = switch (amount) {
      > 0 => ('+\$${_money(amount)}', Palette.green),
      < 0 => ('−\$${_money(amount.abs())}', Palette.red),
      _ when game.stake <= 0 => (
        context.t.user.profile.games.free,
        Palette.inkDim,
      ),
      _ => ('\$${_money(0)}', Palette.inkDim),
    };

    return Column(
      crossAxisAlignment: align,
      mainAxisSize: .min,
      children: [
        Text(
          text,
          maxLines: 1,
          overflow: .ellipsis,
          style: AppText.bodyStrong.copyWith(fontSize: 14, color: color),
        ),
        if (hasDelta) ...[
          const SizedBox(height: 2),
          Text(
            delta > 0 ? '+$delta' : '−${delta.abs()}',
            style: AppText.captionStrong.copyWith(
              fontSize: 12,
              color: delta > 0 ? Palette.green : Palette.red,
            ),
          ),
        ],
      ],
    );
  }

  static String _money(double v) => v.toStringAsFixed(2);
}

/// When a game ended, relatively while that is still useful (`2h ago`,
/// `Yesterday`) and as a date after a week (`Nov 11`), with the exact moment
/// on hover.
class GameDate extends StatelessWidget {
  const GameDate({super.key, required this.at, this.style, this.align});

  final DateTime at;
  final TextStyle? style;
  final TextAlign? align;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: appDate('MMM d, y, HH:mm').format(at),
      child: Text(
        gameWhenLabel(context, at),
        maxLines: 1,
        overflow: .ellipsis,
        textAlign: align,
        style: style ?? AppText.caption.copyWith(fontSize: 12),
      ),
    );
  }
}

/// [at] the way a games table reads it — see [GameDate].
String gameWhenLabel(BuildContext context, DateTime at, {DateTime? now}) {
  final t = context.t.user.profile.games.when;
  final asOf = now ?? clock.now();
  final (unit, value) = relativeTimeBucket(at, now: asOf);

  return switch (unit) {
    .justNow => t.justNow,
    .minutes => t.minutes(n: value),
    .hours => t.hours(n: value),
    .yesterday => t.yesterday,
    .days => t.days(n: value),
    .onDate => appDate(at.year == asOf.year ? 'MMM d' : 'MMM d, y').format(at),
  };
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
