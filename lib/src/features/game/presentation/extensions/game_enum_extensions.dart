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

  /// Accent colour for the variant's glyph — the mockup's `MODE_DOT`
  /// (`design/home-lobby.jsx:10`), read through this app's palette.
  ///
  /// The mockup spends seven hues on nine variants. `palette.dart` deliberately
  /// carries five, and the reason it can: the glyph beside this colour is the
  /// variant's own (`GameVariantIcon`), so the tint is emphasis rather than the
  /// thing telling one mode from another. It used to be — through two
  /// hand-written maps, one covering six variants and one five, which is how
  /// Antichess and Racing Kings ended up painted as Classic.
  Color get color => switch (this) {
    .classic => Palette.yellow,
    .crazyHouse => Palette.blue,
    .chess960 => Palette.blue,
    .kingOfTheHill => Palette.green,
    .threeCheck => Palette.green,
    .atomic => Palette.red,
    .antiChess => Palette.blue,
    .horde => Palette.yellow,
    .racingKings => Palette.red,
  };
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

  /// The bucket's own glyph, where one exists.
  ///
  /// [GameSpeed] is a different enum with a different membership — it has
  /// `ultraBullet` and no `classical` — so the two only overlap on three
  /// values. Null rather than a stand-in: borrowing rapid's stopwatch for a
  /// classical game would say something the asset does not mean.
  // Both sides are dot-shorthands of different enums: the pattern matches a
  // [GameSpeedClass], the value is the [GameSpeed] the return type names.
  GameSpeed? get glyph => switch (this) {
    .bullet => .bullet,
    .blitz => .blitz,
    .rapid => .rapid,
    .classical => null,
  };

  /// Accent colour for the speed badge.
  Color get color => switch (this) {
    .bullet => Palette.red,
    .blitz => Palette.yellow,
    .rapid => Palette.green,
    .classical => Palette.blue,
  };
}
