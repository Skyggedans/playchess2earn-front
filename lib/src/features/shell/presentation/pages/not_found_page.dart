import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/router.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:url_launcher/url_launcher.dart';

/// The global "not found" screen (design `.e404`) — shown for unknown routes and
/// when a page's underlying resource 404s (e.g. a game opened with a
/// non-existent id). Renders inside [MainScaffold], so it inherits the app bar
/// and background gradient.
class NotFoundPage extends HookConsumerWidget {
  const NotFoundPage({super.key});

  /// The mockup sizes the big code as `clamp(96px, 16vw, 168px)`.
  static const double _codeMinSize = 96;
  static const double _codeMaxSize = 168;
  static const double _codeViewportFactor = 0.16;

  /// Where the support line writes to — the address the mockup's system screens
  /// print in their footer.
  static const String _supportEmail = 'support@playchess2earn.com';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.shell.notFound;
    final isSignedIn = ref.watch(currentUserProvider).value != null;
    final width = MediaQuery.sizeOf(context).width;
    final codeSize = (width * _codeViewportFactor).clamp(
      _codeMinSize,
      _codeMaxSize,
    );

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        child: Column(
          mainAxisSize: .min,
          children: [
            _NotFoundCode(size: codeSize, label: l10n.code),
            const SizedBox(height: 18),
            Text(
              l10n.title,
              textAlign: .center,
              style: AppText.display.copyWith(fontSize: 27, letterSpacing: 0.2),
            ),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Text(
                l10n.message,
                textAlign: .center,
                style: AppText.bodyDim.copyWith(fontSize: 14.5, height: 1.55),
              ),
            ),
            // The mockup's 26px margin plus the paragraph's own bottom margin,
            // which is what actually separates the two on screen.
            const SizedBox(height: 40),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: .center,
              children: [
                GoldButton(
                  onPressed: () => const HomeRoute().go(context),
                  child: Text(l10n.lobby),
                ),
                // A guest has no games tab to open — the route would only bounce
                // them to sign-in, so the mockup's second action is dropped.
                if (isSignedIn)
                  GhostButton(
                    onPressed: () =>
                        const MyProfileTabRoute('games').go(context),
                    child: Text(l10n.myGames),
                  ),
              ],
            ),
            const SizedBox(height: 26),
            _SupportLink(
              label: l10n.support,
              onPressed: () => launchUrl(
                Uri(
                  scheme: 'mailto',
                  path: _supportEmail,
                  queryParameters: {
                    'subject': l10n.supportSubject,
                    'body': l10n.supportBody,
                  },
                ),
                mode: .externalApplication,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The oversized `4♞4` (design `.e404-code`): the digits in the display serif,
/// the knight drawn from the bundled piece SVG in gold. The Unicode knight
/// (U+265E) falls back to a colour-emoji font on some platforms — grey and
/// ignoring the tint — so, as with the brand pawn, we draw the vector instead.
class _NotFoundCode extends StatelessWidget {
  const _NotFoundCode({required this.size, required this.label});

  /// The digits' font size; the knight is scaled to match their height.
  final double size;

  /// The plain code ("404"), read out in place of the decorative glyphs.
  final String label;

  /// The knight fills ~73% of its 45×45 viewBox vertically and the digits ~71%
  /// of their em, so a box a touch under the em makes the two the same height.
  static const double _knightScale = 0.97;

  /// The piece is centred in its box while the digits sit on a baseline a
  /// little higher, so the knight is lifted to stand on the same line.
  static const double _knightLift = 0.032;

  @override
  Widget build(BuildContext context) {
    final digit = AppText.display.copyWith(
      fontSize: size,
      height: 1,
      letterSpacing: size * 0.04,
    );

    return Semantics(
      label: label,
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: .min,
          crossAxisAlignment: .center,
          children: [
            Text('4', style: digit),
            Transform.translate(
              offset: Offset(0, -size * _knightLift),
              child: SvgPicture.asset(
                'assets/svg/N.svg',
                width: size * _knightScale,
                height: size * _knightScale,
                colorFilter: const ColorFilter.mode(Palette.yellow, .srcIn),
              ),
            ),
            Text('4', style: digit),
          ],
        ),
      ),
    );
  }
}

/// The faint underlined support line under the actions (design `.e404-support`),
/// brightening on hover.
class _SupportLink extends HookWidget {
  const _SupportLink({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final isHovered = useState(false);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => isHovered.value = true,
      onExit: (_) => isHovered.value = false,
      child: GestureDetector(
        onTap: onPressed,
        child: Text(
          label,
          textAlign: .center,
          style: AppText.captionFaint.copyWith(
            color: isHovered.value ? Palette.inkDim : Palette.inkFaint,
            decoration: .underline,
            decorationColor: isHovered.value
                ? Palette.inkDim
                : Palette.inkFaint,
          ),
        ),
      ),
    );
  }
}
