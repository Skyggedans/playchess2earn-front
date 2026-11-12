import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/colors.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';

/// Presentation helpers for tournaments.
///
/// Every clock here is measured against the server's stamp rather than
/// `DateTime.now()`. A player can move their device clock, and an arena decides
/// money — so what the page counts down to is the server's idea of now, carried
/// on every payload as `serverNow`.

/// `3+0`, `10+5` — the time control as chess sites write it.
String formatTimeControl(int baseMs, int incrementMs) {
  final base = baseMs / 60000;
  final baseLabel = base == base.roundToDouble()
      ? base.round().toString()
      : base.toStringAsFixed(1);

  return '$baseLabel+${incrementMs ~/ 1000}';
}

/// `45 min`, `1h 20 min` — a span as the schedule rows write it.
String formatDuration(Duration duration) {
  final total = duration.inMinutes;

  if (total < 60) return '$total min';

  final hours = total ~/ 60;
  final minutes = total % 60;

  return minutes == 0 ? '${hours}h' : '${hours}h $minutes min';
}

/// `00:12:03` / `12:03` — a countdown, clamped at zero so an overdue clock
/// reads as finished rather than counting backwards.
String formatCountdown(Duration remaining) {
  final safe = remaining.isNegative ? Duration.zero : remaining;
  final hours = safe.inHours;
  final minutes = safe.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = safe.inSeconds.remainder(60).toString().padLeft(2, '0');

  return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
}

/// A coarse "starts in" for a row that is days away, where seconds are noise.
String formatLead(BuildContext context, Duration until) {
  if (until.isNegative) return formatCountdown(Duration.zero);

  if (until.inDays >= 1) {
    final days = until.inDays;

    return days == 1 ? '1 day' : '$days days';
  }

  return formatCountdown(until);
}

/// `17:00 – 18:20` — the row's time range, in the device's own timezone.
String formatTimeRange(DateTime startsAt, DateTime endsAt) =>
    '${formatClock(startsAt)} – ${formatClock(endsAt)}';

String formatClock(DateTime at) {
  final local = at.toLocal();

  return '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}';
}

/// `Sat 5 Sep, 20:00` — a start the organizer is choosing, so it carries its
/// date. The review step used to print the bare time of day, which for a
/// tournament three days out said almost nothing.
String formatStartsAt(DateTime at) {
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  final local = at.toLocal();

  return '${days[local.weekday - 1]} ${local.day} ${months[local.month - 1]}, '
      '${formatClock(local)}';
}

/// Money as the design writes it: `1,500`, `22.56` — grouped, and without
/// trailing noise.
///
/// For display only. A text field takes [formatCoinAmount], whose plain digits
/// the field can parse back.
String formatMoney(double amount) => formatCoinAmountGrouped(amount);

/// The tone a speed bucket is drawn in, matching the schedule's colour coding.
Color speedTone(GameSpeedClass speed) => switch (speed) {
  .bullet => Palette.heartPink,
  .blitz => Palette.yellow,
  .rapid => Palette.blue,
  .classical => Palette.green,
};

/// Ordinal label for a prize place, localized.
String formatPlace(BuildContext context, int place) {
  final t = context.t.tournaments.detail.place;

  return switch (place) {
    1 => t.first,
    2 => t.second,
    3 => t.third,
    _ => t.nth(place: place),
  };
}

/// What a schedule row's status chip says.
String formatStatus(BuildContext context, TournamentStatus status) {
  final t = context.t.tournaments.status;

  return switch (status) {
    .scheduled => t.upcoming,
    .running || .finishing => t.live,
    .completed => t.ended,
    .canceled => t.canceled,
    .unknown => t.upcoming,
  };
}

/// The colour a status chip is drawn in.
Color statusTone(TournamentStatus status) => switch (status) {
  .running || .finishing => Palette.green,
  .completed || .canceled => Palette.inkFaint,
  .scheduled || .unknown => Palette.yellow,
};

/// The tone a per-game score chip takes: nothing, a draw, a win, a hot win.
Color scoreTone(int points) => switch (points) {
  0 => Palette.inkFaint,
  1 => Palette.ink,
  2 => Palette.blue,
  _ => Palette.yellow,
};

/// The prize model's one-line note under the pool figure.
String formatPrizeNote(BuildContext context, TournamentPrizePool prize) {
  final t = context.t.tournaments.prizeModel;

  // A free event settles too — with nothing to pay. Calling that "paid out"
  // under a cancelled arena read as money having moved.
  if (prize.isPaidOut && prize.model != .free) return t.paidOut;

  return switch (prize.model) {
    .free || .unknown => t.freeNote,
    .funded => t.fundedNote,
    .paidEntry => t.paidEntryNote,
  };
}

/// A localized description of the tournament's rating window, or null when it
/// admits everyone.
String? formatRatingWindow(BuildContext context, int? min, int? max) {
  final t = context.t.tournaments.detail;

  if (min != null && max != null) {
    return t.ratingRange(min: min, max: max);
  }

  if (min != null) return t.ratingFrom(min: min);

  if (max != null) return t.ratingUpTo(max: max);

  return null;
}

/// A sponsor's accent, or the house gold when the brand has not chosen one —
/// or chose something we cannot parse.
Color sponsorAccent(String? hex) => parseHexColor(hex) ?? Palette.yellow;
