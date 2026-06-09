import 'package:flutter/widgets.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// `.hp-hero` — greeting headline + subtitle.
///
/// Centered when [stacked] (the design centers the hero once form + lobby
/// collapse into one column at ≤980px).
class HeroSection extends StatelessWidget {
  const HeroSection({super.key, required this.nickname, this.stacked = false});

  final String nickname;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t;
    final align = stacked ? TextAlign.center : TextAlign.start;

    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 30, 0, 22),
      child: Column(
        crossAxisAlignment: stacked ? .center : .start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${l10n.home.hero.greeting(nickname: nickname)} ',
                ),
                TextSpan(
                  text: l10n.home.hero.callToWin,
                  style: const TextStyle(color: Palette.yellow),
                ),
              ],
            ),
            textAlign: align,
            style: AppText.display.copyWith(fontSize: stacked ? 32 : 40),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(
                l10n.home.hero.subtitle,
                textAlign: align,
                style: const TextStyle(
                  fontSize: 16,
                  height: 1.5,
                  color: Palette.inkDim,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
