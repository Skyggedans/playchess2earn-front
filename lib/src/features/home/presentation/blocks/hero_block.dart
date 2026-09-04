import 'package:flutter/widgets.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// `.hp-hero h1` — `clamp(30px, 3.4vw, 42px)`, re-declared at `≤680`.
const _heroRamp = FontRamp(min: 30, vw: 3.4, max: 42);
const _heroRampPhone = FontRamp(min: 25, vw: 7.5, max: 33);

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

    final isPhone = MediaQuery.sizeOf(context).width <= Breakpoints.phone;

    return Padding(
      padding: isPhone
          ? const EdgeInsets.fromLTRB(0, 22, 0, 14)
          : const EdgeInsets.fromLTRB(0, 30, 0, 22),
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
            style: AppText.display.ramped(
              context,
              _heroRamp,
              at: Breakpoints.phone,
              narrower: _heroRampPhone,
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(
                l10n.home.hero.subtitle,
                textAlign: align,
                style: AppText.bodyDim.copyWith(fontSize: isPhone ? 15 : 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
