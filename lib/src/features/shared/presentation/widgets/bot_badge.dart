import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The computer's mark (EG-883): a small "BOT" chip with a robot glyph,
/// drawn beside a bot's nickname wherever it appears, so a bot can never be
/// taken for a person. Says "Computer opponent" on hover and to a screen
/// reader.
class BotBadge extends StatelessWidget {
  const BotBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.common.bot;

    return Tooltip(
      message: l10n.tooltip,
      child: Semantics(
        label: l10n.tooltip,
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: Palette.navy3,
            borderRadius: const BorderRadius.all(Radius.circular(5)),
            border: Border.all(color: Palette.lineStrong),
          ),
          child: Row(
            mainAxisSize: .min,
            spacing: 4,
            children: [
              const Icon(
                Icons.smart_toy_rounded,
                size: 12,
                color: Palette.blueBright,
              ),
              Text(
                l10n.badge,
                maxLines: 1,
                style: AppText.badge.copyWith(
                  color: Palette.ink,
                  letterSpacing: .6,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
