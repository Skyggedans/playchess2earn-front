import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';

/// Localized display name for a mode key (`classic`, `crazy`, …), reusing the
/// app's existing `gameVariant_*` strings so the redesign shares one catalog.
String homeModeLabel(BuildContext context, String key) {
  final l10n = context.t;

  return switch (key) {
    'crazy' => l10n.game.gameVariant.crazyHouse,
    'c960' => l10n.game.gameVariant.chess960,
    'koth' => l10n.game.gameVariant.kingOfTheHill,
    'three' => l10n.game.gameVariant.threeCheck,
    'atomic' => l10n.game.gameVariant.atomic,
    'anti' => l10n.game.gameVariant.antiChess,
    'horde' => l10n.game.gameVariant.horde,
    'racing' => l10n.game.gameVariant.racingKings,
    _ => l10n.game.gameVariant.classic,
  };
}

/// Maps the design bundle's icon names (`ui.jsx` `ICONS`) to Material glyphs.
/// A faithful visual stand-in for the mockup's custom SVG set.
IconData homeIcon(String name) => switch (name) {
  'search' => Icons.search,
  'bell' => Icons.notifications_outlined,
  'mail' => Icons.mail_outline,
  'board' => Icons.grid_view_rounded,
  'user' => Icons.person_outline,
  'gear' => Icons.settings_outlined,
  'caret' => Icons.keyboard_arrow_down_rounded,
  'clock' => Icons.schedule,
  'shield' => Icons.shield_outlined,
  'check' => Icons.check_rounded,
  'close' => Icons.close_rounded,
  'plus' => Icons.add_rounded,
  'bolt' => Icons.bolt,
  'trophy' => Icons.emoji_events_outlined,
  'home' => Icons.home_outlined,
  'flag' => Icons.flag_outlined,
  _ => Icons.circle_outlined,
};
