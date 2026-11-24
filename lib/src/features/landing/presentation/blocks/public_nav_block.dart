import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/i18n/providers.dart';
import 'package:playchess2earn/src/core/i18n/widgets/language_picker.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/core/widgets/pulsing_dot.dart';
import 'package:playchess2earn/src/features/auth/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/integration/widgets.dart';

/// At or below this window width the live-game link gives way, as the
/// mockup's `.lp-nav-watch { display: none }` does at 720px.
const double _watchLinkMinWidth = 720;

/// Below this the brand mark, the account action and "Start playing" no longer
/// fit with the button's full padding, so the button tightens.
const double _compactNavWidth = 420;

/// The landing's public top bar. `/welcome` is the only full-bleed page (drawn
/// without [MainScaffold]), so this stands in for the shell's [AppBar] — and
/// mirrors it: the shared gold-vector [MainLogo] on the left, which leads to
/// the lobby, the [UserAccountButton] — "Sign in" for a guest, the account for
/// a member — the same [AppLayout.appBarHeight] and edge-to-edge surface.
/// Reuses those widgets rather than restyled copies so it can't drift from the
/// standard bar.
///
/// Beside the account action sit the mockup's two landing CTAs: "Watch a live
/// game" ([onWatch]) and the gold "Start playing" ([onStart]) — the same
/// handlers the hero's buttons take.
///
/// A guest also gets the language control here (EG-816): a member reaches the
/// picker through the account menu, a guest had no way to it at all.
class PublicNav extends ConsumerWidget {
  const PublicNav({super.key, required this.onStart, required this.onWatch});

  final VoidCallback onStart;
  final VoidCallback onWatch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.landing.nav;
    final width = MediaQuery.sizeOf(context).width;
    final hasWatchLink = width > _watchLinkMinWidth;
    final isCompact = width < _compactNavWidth;
    final isGuest = ref.watch(currentUserProvider).value == null;

    return SizedBox(
      height: AppLayout.appBarHeight,
      child: ColoredBox(
        color: context.appColors.backgroundSwatch.shade500,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: isCompact ? 10 : 16),
          // The logo and the actions share the row by flex rather than by
          // measured widths: on a phone the actions scale down as one group
          // instead of pushing the account button off the edge, and the
          // wordmark gives way where the shell's bar drops it too.
          child: Row(
            children: [
              Flexible(
                flex: 2,
                child: MainLogo(hasWordmark: width > Breakpoints.tinyPhone),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: FittedBox(
                    fit: .scaleDown,
                    alignment: AlignmentDirectional.centerEnd,
                    child: Row(
                      mainAxisSize: .min,
                      children: [
                        if (hasWatchLink) ...[
                          _WatchLink(label: t.watch, onTap: onWatch),
                          const SizedBox(width: 10),
                        ],
                        if (isGuest) ...[
                          _LanguageButton(tooltip: t.language),
                          SizedBox(width: isCompact ? 4 : 6),
                        ],
                        const UserAccountButton(),
                        SizedBox(width: isCompact ? 6 : 10),
                        GoldButton(
                          onPressed: onStart,
                          padding: isCompact
                              ? const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 9,
                                )
                              : const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 11,
                                ),
                          child: Text(
                            t.start,
                            maxLines: 1,
                            style: AppText.captionStrong.copyWith(
                              fontSize: isCompact ? 13 : 14,
                              color: Palette.onPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "● Watch a live game" (mockup `.lp-nav-watch`): a dimmed text link led by
/// the live pulse.
class _WatchLink extends StatelessWidget {
  const _WatchLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: AppRadii.brMd,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          mainAxisSize: .min,
          spacing: 8,
          children: [
            const PulsingDot(color: Palette.green, size: 8),
            Text(
              label,
              style: AppText.bodyBold.copyWith(
                fontWeight: FontWeight.w800,
                color: Palette.inkDim,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The guest's language control: a globe and the current language's code,
/// opening the same picker the account menu does.
class _LanguageButton extends ConsumerWidget {
  const _LanguageButton({required this._tooltip});

  final String _tooltip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(appLanguageProvider);

    return Tooltip(
      message: _tooltip,
      child: InkWell(
        key: E2eKeys.landingLanguage,
        borderRadius: AppRadii.brMd,
        onTap: () => showLanguagePicker(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Row(
            mainAxisSize: .min,
            spacing: 6,
            children: [
              const Icon(
                Icons.language_rounded,
                size: 18,
                color: Palette.inkDim,
              ),
              Text(
                language.code.toUpperCase(),
                style: AppText.captionStrong.copyWith(color: Palette.inkDim),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
