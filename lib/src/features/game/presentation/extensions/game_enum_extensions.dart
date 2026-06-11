import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

extension GameVariantL10n on GameVariant {
  /// Localized display name, reusing the app's existing `gameVariant_*` strings
  /// so callers share one catalog.
  String label(BuildContext context) {
    final l10n = context.t;

    return switch (this) {
      .crazyHouse => l10n.game.gameVariant.crazyHouse,
      .chess960 => l10n.game.gameVariant.chess960,
      .kingOfTheHill => l10n.game.gameVariant.kingOfTheHill,
      .threeCheck => l10n.game.gameVariant.threeCheck,
      .atomic => l10n.game.gameVariant.atomic,
      .antiChess => l10n.game.gameVariant.antiChess,
      .horde => l10n.game.gameVariant.horde,
      .racingKings => l10n.game.gameVariant.racingKings,
      .classic => l10n.game.gameVariant.classic,
    };
  }

  /// Short one-line rules summary shown under the variant in the create-game
  /// picker.
  String description(BuildContext context) {
    final l10n = context.t;

    return switch (this) {
      .crazyHouse => l10n.home.modeDesc.crazy,
      .chess960 => l10n.home.modeDesc.c960,
      .kingOfTheHill => l10n.home.modeDesc.koth,
      .threeCheck => l10n.home.modeDesc.three,
      .atomic => l10n.home.modeDesc.atomic,
      .antiChess => l10n.home.modeDesc.anti,
      .horde => l10n.home.modeDesc.horde,
      .racingKings => l10n.home.modeDesc.racing,
      .classic => l10n.home.modeDesc.classic,
    };
  }
}

extension GameSpeedClassUi on GameSpeedClass {
  /// Localized label, reusing the app's `gameRating_*` strings.
  String label(BuildContext context) {
    final l10n = context.t;

    return switch (this) {
      .bullet => l10n.game.gameRating.bullet,
      .blitz => l10n.game.gameRating.blitz,
      .rapid => l10n.game.gameRating.rapid,
      .classical => l10n.home.speed.classical,
    };
  }

  /// Accent colour for the speed badge.
  Color get color => switch (this) {
    .bullet => Palette.red,
    .blitz => Palette.yellow,
    .rapid => Palette.green,
    .classical => Palette.blue,
  };
}
