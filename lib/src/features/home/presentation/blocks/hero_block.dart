import 'package:flutter/widgets.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// `.hp-hero` — greeting headline + subtitle.
///
/// Centered when stacked — the design centers the hero once form + lobby
/// collapse into one column, at `Breakpoints.laptop`.
class HeroBlock extends StatelessWidget {
  const HeroBlock({super.key, required this._nickname, this._stacked = false});

  /// Null until the signed-in user resolves; the greeting then drops the name
  /// instead of standing in a placeholder one.
  final String? _nickname;
  final bool _stacked;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t;
    final align = _stacked ? TextAlign.center : TextAlign.start;
    final nickname = _nickname;

    final greeting = nickname == null
        ? l10n.home.hero.greetingAnon
        : l10n.home.hero.greeting(nickname: nickname);

    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 30, 0, 22),
      child: Column(
        crossAxisAlignment: _stacked ? .center : .start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '$greeting '),
                TextSpan(
                  text: l10n.home.hero.callToWin,
                  style: const TextStyle(color: Palette.yellow),
                ),
              ],
            ),
            textAlign: align,
            style: AppText.display.copyWith(fontSize: _stacked ? 32 : 40),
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
