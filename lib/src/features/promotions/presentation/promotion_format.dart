import 'dart:math' as math;

import 'package:dartchess/dartchess.dart' as dc;
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/promotions/domain/entities/promotion.dart';
import 'package:playchess2earn/src/features/promotions/domain/enums/promotion_enums.dart';
import 'package:playchess2earn/src/features/wallet/integration/formatting.dart';

/// A USD amount the way the wallet writes one — `$25.00`.
String promotionAmount(double value) => walletAmount(value);

/// A probability in 0..1 as a readable percentage: one decimal from 10 %,
/// two from 1 %, and two significant digits below that, so a 1-in-5 000
/// chance reads `0.021%` rather than rounding to nothing.
String oddsPercent(double probability) {
  final percent = probability * 100;

  if (percent <= 0) return '0%';

  final digits = switch (percent) {
    >= 10 => 1,
    >= 1 => 2,
    _ => math.max(2, 1 - (math.log(percent) / math.ln10).floor()),
  };

  final format = NumberFormat.decimalPatternDigits(
    locale: appDateLocale,
    decimalDigits: digits,
  );

  return '${format.format(percent)}%';
}

/// "1 in N" for a chance below 1 %, where a percentage stops meaning much.
String? oddsOneIn(BuildContext context, double probability) {
  if (probability <= 0 || probability >= 0.01) return null;

  final n = NumberFormat.decimalPattern(
    appDateLocale,
  ).format((1 / probability).round());

  return context.t.promotions.odds.oneIn(n: n);
}

/// The name a tier reads as.
String tierLabel(BuildContext context, PrizeTier tier) {
  final t = context.t.promotions.tiers;

  return switch (tier) {
    .gift => t.gift,
    .knight => t.knight,
    .bishop => t.bishop,
    .rook => t.rook,
    .queen => t.queen,
    .king => t.king,
    .unknown => t.unknown,
  };
}

/// The piece a promoted tier is drawn as, from the app's own piece set.
dc.PieceKind? pieceKindOf(PrizeTier tier) => switch (tier) {
  .knight => dc.PieceKind.whiteKnight,
  .bishop => dc.PieceKind.whiteBishop,
  .rook => dc.PieceKind.whiteRook,
  .queen => dc.PieceKind.whiteQueen,
  .king => dc.PieceKind.whiteKing,
  _ => null,
};

/// What a prize line pays, in a few words: `$25.00`, `5 AI analysis
/// credits`, `Trophy`.
String prizeShort(BuildContext context, PromotionPrize prize) {
  final t = context.t.promotions;

  return switch (prize.kind) {
    .cash => promotionAmount(prize.amountUsd),
    .aiCredits => t.prize.credits(n: prize.credits ?? 0),
    .trophy || .unknown => t.winners.trophy,
  };
}

/// The time [left], in its two largest units.
String durationLeft(BuildContext context, Duration left) {
  final t = context.t.promotions.duration;
  final days = left.inDays;
  final hours = left.inHours % 24;
  final minutes = math.max(1, left.inMinutes % 60);

  if (days > 0) {
    return hours > 0
        ? '${t.days(n: days)} ${t.hours(n: hours)}'
        : t.days(n: days);
  }

  if (left.inHours > 0) return '${t.hours(n: hours)} ${t.minutes(n: minutes)}';

  return t.minutes(n: minutes);
}

/// A campaign's period as a range of dates, in UTC as the back counts it.
String periodRange(BuildContext context, DateTime start, DateTime end) {
  final format = DateFormat.yMMMd(appDateLocale).add_Hm();

  return context.t.promotions.period.range(
    start: format.format(start.toUtc()),
    end: format.format(end.toUtc()),
  );
}

/// The sentence a refusal reads as.
String refusalText(BuildContext context, PromotionRefusal refusal) {
  final t = context.t.promotions.refusal;

  return switch (refusal) {
    .notLive => t.notLive,
    .notEligible => t.notEligible,
    .noPawns => t.noPawns,
    .dailyCap => t.dailyCap,
    .regionExcluded => t.regionExcluded,
    .attemptFinished => t.attemptFinished,
    .timeout => t.timeout,
    .selfExcluded => t.selfExcluded,
    .geoBlocked => t.geoBlocked,
    .geoFreePlayOnly => t.geoFreePlayOnly,
    .accountLocked => t.accountLocked,
    .forbidden => t.forbidden,
    .signInRequired => t.signInRequired,
    .notFound => t.notFound,
    .failed => t.failed,
  };
}
