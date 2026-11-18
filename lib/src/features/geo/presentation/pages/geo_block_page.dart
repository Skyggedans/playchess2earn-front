import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/geo/application/geo_provider.dart';
import 'package:playchess2earn/src/features/geo/domain/entities/geo_status.dart';
import 'package:playchess2earn/src/features/geo/presentation/widgets/geo_free_play_card.dart';
import 'package:playchess2earn/src/features/geo/presentation/widgets/geo_notify_row.dart';
import 'package:playchess2earn/src/features/shell/integration/widgets.dart';

/// The jurisdiction wall (mockup `#geo`), shown instead of the app to a visitor
/// whose region we do not serve.
///
/// Mounted by the router's `GeoGate` in place of every ordinary route, so it
/// brings its own chrome. It links to exactly two places: the published
/// jurisdiction list, and — where the region still allows it — free play.
class GeoBlockPage extends ConsumerWidget {
  const GeoBlockPage({super.key, required this.status});

  final GeoStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: Palette.navy1,
      body: Container(
        decoration: const BoxDecoration(
          // The mockup's radial wash from the top edge.
          gradient: RadialGradient(
            center: Alignment(0, -1.1),
            radius: 1.15,
            colors: [Color(0x1AE3B172), Color(0x00E3B172)],
            stops: [0, 0.65],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final horizontal = constraints.isNarrowerThan(Breakpoints.desktop)
                  ? 28.0
                  : 56.0;

              return Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(horizontal, 30, horizontal, 0),
                    child: const Align(
                      alignment: .centerLeft,
                      child: MainLogo(),
                    ),
                  ),
                  Expanded(
                    // The auth pages' scroll sandwich: centred while it fits,
                    // scrollable when it does not — without which the notify
                    // field disappears under a phone keyboard.
                    child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal: horizontal,
                        vertical: 40,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 540),
                          child: _Body(status: status),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(horizontal, 0, horizontal, 26),
                    child: const _LegalLine(),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.status});

  final GeoStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.geo.block;
    final country = status.countryName ?? status.countryCode;

    return Column(
      crossAxisAlignment: .center,
      mainAxisSize: .min,
      children: [
        Pill(
          child: Row(
            mainAxisSize: .min,
            children: [
              const Icon(Icons.public, size: 12),
              const SizedBox(width: 6),
              Text(t.pill),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          t.title,
          textAlign: .center,
          style: AppText.display.copyWith(fontSize: 38),
        ),
        const SizedBox(height: 14),
        // Named only when we actually placed the address. Inventing a country
        // on the screen that refuses somebody service would be the worst place
        // to be confidently wrong.
        country == null
            ? Text(
                t.bodyUnknown,
                textAlign: .center,
                style: AppText.bodyDim.copyWith(fontSize: 15, height: 1.6),
              )
            : Text.rich(
                _bodyWithCountry(t.bodyKnown(country: country), country),
                textAlign: .center,
                style: AppText.bodyDim.copyWith(fontSize: 15, height: 1.6),
              ),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: () => context.go('/eligible-jurisdictions'),
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                t.eligibleLink,
                style: AppText.captionStrong.copyWith(
                  fontSize: 13.5,
                  color: Palette.yellow,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        const GeoNotifyRow(),
        if (status.decision == GeoDecision.freePlayOnly)
          GeoFreePlayCard(
            onPlayFree: () async {
              await ref.read(geoNoticeAckProvider.notifier).acknowledge();

              if (context.mounted) context.go('/');
            },
          ),
      ],
    );
  }

  /// Emphasises the country inside the sentence, the way the mockup's `<b>`
  /// does, without splitting the copy into fragments translators cannot reorder.
  TextSpan _bodyWithCountry(String body, String country) {
    final index = body.indexOf(country);

    if (index < 0) return TextSpan(text: body);

    return TextSpan(
      children: [
        TextSpan(text: body.substring(0, index)),
        TextSpan(
          text: country,
          style: AppText.bodyBold.copyWith(fontSize: 15, height: 1.6),
        ),
        TextSpan(text: body.substring(index + country.length)),
      ],
    );
  }
}

/// The footer (mockup `.geo-legal`): 18+ and play responsibly, then Terms and
/// Privacy as links — both documents stay readable behind the wall, as the
/// auth footnote's do (EG-754).
///
/// A [HookWidget] because a [TextSpan.recognizer] has to be disposed.
class _LegalLine extends HookWidget {
  const _LegalLine();

  @override
  Widget build(BuildContext context) {
    final t = context.t.geo.block;
    final terms = useMemoized(TapGestureRecognizer.new);
    final privacy = useMemoized(TapGestureRecognizer.new);

    useEffect(() {
      return () {
        terms.dispose();
        privacy.dispose();
      };
    }, const []);

    terms.onTap = () => context.go('/terms');
    privacy.onTap = () => context.go('/privacy');

    final baseStyle = AppText.captionFaint.copyWith(fontSize: 11.5);

    final linkStyle = baseStyle.copyWith(
      color: Palette.inkDim,
      decoration: .underline,
      decorationColor: Palette.line,
    );

    return Text.rich(
      TextSpan(
        style: baseStyle,
        children: [
          TextSpan(text: t.legal),
          const TextSpan(text: ' · '),
          TextSpan(text: t.terms, style: linkStyle, recognizer: terms),
          const TextSpan(text: ' · '),
          TextSpan(text: t.privacy, style: linkStyle, recognizer: privacy),
        ],
      ),
      textAlign: .center,
    );
  }
}
