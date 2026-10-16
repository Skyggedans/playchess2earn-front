import 'package:flutter/widgets.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';

/// What a mission is called, on the brand's side and on the player's.
///
/// Two vocabularies for the same catalog on purpose. A brand is composing a
/// plan — "Play 3 games in the tournament" — and a player is looking at a card
/// mid-event, where "Play 3 games" is the whole sentence. Localised here rather
/// than on the enum, which is domain and must not reach for a `BuildContext`.
String missionTitle(
  BuildContext context,
  MissionTemplateKind template, {
  required int threshold,
}) {
  final t = context.t.sponsor.brand.campaigns.missions.templates;

  return switch (template) {
    .finishEvent => t.finishEvent,
    .playGames => t.playGames(count: threshold),
    .solvePuzzle => t.solvePuzzle,
    .puzzleStreak => t.puzzleStreak(count: threshold),
    .bringAFriend => t.bringAFriend,
    .watchMinutes => t.watchMinutes(count: threshold),
    .brandQuiz => t.brandQuiz,
    .newsletterOptIn => t.newsletterOptIn,
    .unknown => t.unknown,
  };
}

/// The player-facing name, shorter because the card has less room and more
/// context.
String missionCardTitle(
  BuildContext context,
  MissionTemplateKind template, {
  required int threshold,
}) {
  final t = context.t.sponsor.missions.templates;

  return switch (template) {
    .finishEvent => t.finishEvent,
    .playGames => t.playGames(count: threshold),
    .solvePuzzle => t.solvePuzzle,
    .puzzleStreak => t.puzzleStreak(count: threshold),
    .bringAFriend => t.bringAFriend,
    .watchMinutes => t.watchMinutes(count: threshold),
    .brandQuiz => t.brandQuiz,
    .newsletterOptIn => t.newsletterOptIn,
    .unknown => t.unknown,
  };
}

/// The line under a mission on the player's card.
///
/// Every one of these says what the mission does *not* measure, because that is
/// the thing a player has no other way of learning and the thing the fair-play
/// rule turns on.
String? missionCardSubtitle(
  BuildContext context,
  MissionTemplateKind template, {
  required int threshold,
}) {
  final t = context.t.sponsor.missions.subs;

  return switch (template) {
    .finishEvent => t.finishEvent,
    .playGames => t.playGames(count: threshold),
    .solvePuzzle => t.solvePuzzle,
    .puzzleStreak => t.puzzleStreak,
    .bringAFriend => t.bringAFriend,
    .watchMinutes => t.watchMinutes,
    .brandQuiz => t.brandQuiz,
    .newsletterOptIn => t.newsletterOptIn,
    .unknown => null,
  };
}

/// Where a brand's quiz stands with a reviewer.
String quizStatusLabel(BuildContext context, SponsorQuizStatus status) {
  final t = context.t.sponsor.brand.campaigns.missions.quiz.status;

  return switch (status) {
    .draft => t.draft,
    .pendingReview => t.pendingReview,
    .approved => t.approved,
    .rejected => t.rejected,
    .unknown => t.unknown,
  };
}

/// The chip on a quiz mission's row: the same four states, in the words a
/// campaign's mission list uses. Null for a status this build predates — it
/// says nothing rather than a wrong thing.
String? quizChipLabel(BuildContext context, SponsorQuizStatus status) {
  final t = context.t.sponsor.brand.campaigns.missions.quiz.chip;

  return switch (status) {
    .draft => t.draft,
    .pendingReview => t.pendingReview,
    .approved => t.approved,
    .rejected => t.rejected,
    .unknown => null,
  };
}

Color quizStatusTone(SponsorQuizStatus status) => switch (status) {
  .approved => Palette.green,
  .pendingReview => Palette.caution,
  .rejected => Palette.red,
  .draft || .unknown => Palette.inkDim,
};

String missionStatusLabel(BuildContext context, MissionStatus status) {
  final t = context.t.sponsor.brand.campaigns.missions.status;

  return switch (status) {
    .draft => t.draft,
    .active => t.active,
    .exhausted => t.exhausted,
    .ended => t.ended,
    .refunded => t.refunded,
    .unknown => t.unknown,
  };
}

Color missionStatusTone(MissionStatus status) => switch (status) {
  .active => Palette.green,
  .draft => Palette.inkDim,
  .exhausted => Palette.caution,
  .ended || .refunded || .unknown => Palette.inkFaint,
};

/// The chip on a player's mission row. The catalog's five groups.
///
/// A raw string rather than an enum: the category is descriptive, the server
/// owns the grouping, and a group this build predates should read as itself
/// rather than as "unknown".
String missionCategoryLabel(BuildContext context, String category) {
  final t = context.t.sponsor.missions.categories;

  return switch (category) {
    'PRESENCE' => t.PRESENCE,
    'AUDIENCE' => t.AUDIENCE,
    'SKILL' => t.SKILL,
    'BRAND' => t.BRAND,
    'ADVOCACY' => t.ADVOCACY,
    _ => category,
  };
}

/// A trigger as the mockup writes it: `TOURNAMENT_FINISHED` becomes
/// `tournament.finished` — lower case, the first underscore a dot.
String missionTriggerCode(String trigger) =>
    trigger.toLowerCase().replaceFirst('_', '.');
