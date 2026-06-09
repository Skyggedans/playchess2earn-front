import 'package:flutter/material.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/network/converters.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_side_selection.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_variant.dart';

/// Internal shared helpers for the `CreateGameForm` sub-sections. They map the
/// form's compact UI keys to/from the [Game] draft, so each section can read its
/// value straight off the draft and write back through `onGameUpdated`.

const modeKeys = [
  'classic',
  'crazy',
  'c960',
  'koth',
  'three',
  'atomic',
  'anti',
  'horde',
  'racing',
];

/// Popular `base + increment` presets (minutes, seconds).
const popularTimes = <(int, int)>[
  (1, 0),
  (3, 2),
  (5, 0),
  (10, 0),
  (15, 10),
  (30, 0),
];

GameVariant variantOf(String mode) => switch (mode) {
  'crazy' => .crazyHouse,
  'c960' => .chess960,
  'koth' => .kingOfTheHill,
  'three' => .threeCheck,
  'atomic' => .atomic,
  'anti' => .antiChess,
  'horde' => .horde,
  'racing' => .racingKings,
  _ => .classic,
};

String modeKeyOf(GameVariant variant) => switch (variant) {
  .crazyHouse => 'crazy',
  .chess960 => 'c960',
  .kingOfTheHill => 'koth',
  .threeCheck => 'three',
  .atomic => 'atomic',
  .antiChess => 'anti',
  .horde => 'horde',
  .racingKings => 'racing',
  .classic => 'classic',
};

GameSideSelection sideOf(String color) => switch (color) {
  'w' => .white,
  'b' => .black,
  _ => .random,
};

String colorOf(GameSideSelection side) => switch (side) {
  .white => 'w',
  .black => 'b',
  .random => 'rand',
};

String modeDesc(Translations l10n, String key) => switch (key) {
  'crazy' => l10n.home.modeDesc.crazy,
  'c960' => l10n.home.modeDesc.c960,
  'koth' => l10n.home.modeDesc.koth,
  'three' => l10n.home.modeDesc.three,
  'atomic' => l10n.home.modeDesc.atomic,
  'anti' => l10n.home.modeDesc.anti,
  'horde' => l10n.home.modeDesc.horde,
  'racing' => l10n.home.modeDesc.racing,
  _ => l10n.home.modeDesc.classic,
};

String speedLabel(Translations l10n, String speed) => switch (speed) {
  'Bullet' => l10n.game.gameRating.bullet,
  'Blitz' => l10n.game.gameRating.blitz,
  'Rapid' => l10n.game.gameRating.rapid,
  _ => l10n.home.speed.classical,
};

String speedClass(int base, int inc) {
  final est = base * 60 + 40 * inc;

  if (est < 180) {
    return 'Bullet';
  }

  if (est < 480) {
    return 'Blitz';
  }

  if (est < 1500) {
    return 'Rapid';
  }

  return 'Classical';
}

Color speedColor(String speed) => switch (speed) {
  'Bullet' => Palette.red,
  'Blitz' => Palette.yellow,
  'Rapid' => Palette.green,
  _ => Palette.blue,
};

/// The whole-USDT stake currently held in the draft.
int betAmount(Game game) => moneyToDouble(game.bet).round();

/// Builds a USDT [Money] for a whole-unit [amount].
Money betMoney(int amount) => Money.fromNum(amount, isoCode: 'USDT');

/// The small caps label that heads each field block.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.padded = true});

  final String text;
  final bool padded;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: padded ? 9 : 0),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          letterSpacing: .3,
          color: Palette.ink,
        ),
      ),
    );
  }
}
