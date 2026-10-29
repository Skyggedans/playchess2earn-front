import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/user/integration/performance.dart';

/// The words a period wears, and how its chart is labelled.
///
/// An extension rather than fields on the entity: these are presentation, and
/// the server deliberately sends no labels so the buckets can be read in the
/// viewer's own zone rather than the server's.
extension PerformancePeriodText on PerformancePeriod {
  /// The segmented control's own label — "Day", "Week", "Month".
  String label(BuildContext context) => switch (this) {
    .day => context.t.home.stats.periodDay,
    .week => context.t.home.stats.periodWeek,
    .month => context.t.home.stats.periodMonth,
  };

  /// How the window reads inside a sentence — "today", "this week".
  String unit(BuildContext context) => switch (this) {
    .day => context.t.home.stats.unitDay,
    .week => context.t.home.stats.unitWeek,
    .month => context.t.home.stats.unitMonth,
  };

  /// The comparison against the window before this one.
  ///
  /// Three keys rather than one with a noun slot: "vs previous {unit}" needs a
  /// bare noun where [unit] is a phrase, and a language that inflects it would
  /// have nowhere to say so.
  String vsPrevious(BuildContext context, int pct) => switch (this) {
    .day => context.t.home.stats.vsPreviousDay(pct: pct),
    .week => context.t.home.stats.vsPreviousWeek(pct: pct),
    .month => context.t.home.stats.vsPreviousMonth(pct: pct),
  };

  /// The label under one chart column, read in the viewer's zone.
  String bucketLabel(DateTime startAt, int index) => switch (this) {
    .day => DateFormat.j(appDateLocale).format(startAt),
    .week => DateFormat.E(appDateLocale).format(startAt),
    .month => 'W${index + 1}',
  };
}
