import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:playchess2earn/src/features/settings/presentation/settings_section.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/saved_toast.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/danger_section.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/game_section.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/notifications_section.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/payments_section.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/privacy_section.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/profile_section.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/responsible_play_section.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/security_section.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_nav.dart';

/// Content column cap (mockup `.st { max-width: 1100px }`).
const double _pageMaxWidth = 1100;

/// Sidebar width on wide layouts (mockup `.st-layout` first column).
const double _navWidth = 230;

/// Below this content width the sidebar collapses to a horizontal strip.
const double _compactBreakpoint = Breakpoints.tablet;

/// How long the "Saved" toast stays visible after an autosave.
const Duration _toastDuration = Duration(milliseconds: 1800);

/// The width [PageContent] will give the section column, from the width the
/// page itself was handed.
///
/// The tier is decided on the content column rather than on the window: the
/// gutter is a width ladder of its own, and a layout that flipped on the
/// window would change tier at a different size than the column it describes.
double _contentWidthOf(BuildContext context, BoxConstraints constraints) {
  final side = AppLayout.sidePaddingFor(MediaQuery.sizeOf(context).width);

  return (constraints.maxWidth - side * 2).clamp(0, _pageMaxWidth);
}

/// The Settings page: hero, section sidebar and the active section's cards,
/// with a fixed "Saved" toast confirming every autosave. The active section is
/// driven by the URL (`/settings/<slug>`); bare `/settings` shows Profile.
class SettingsPage extends HookConsumerWidget {
  const SettingsPage({super.key, this.sectionSlug});

  /// The section slug from the route (`/settings/:section`), or null for the
  /// bare `/settings` path.
  final String? sectionSlug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final section = SettingsSection.fromSlug(sectionSlug);
    final isToastVisible = useState(false);
    final isToastError = useState(false);
    final toastTimer = useRef<Timer?>(null);

    useEffect(
      () =>
          () => toastTimer.value?.cancel(),
      const [],
    );

    void flashToast({required bool isError}) {
      isToastError.value = isError;
      isToastVisible.value = true;
      toastTimer.value?.cancel();
      toastTimer.value = Timer(_toastDuration, () {
        isToastVisible.value = false;
      });
    }

    ref.listen(settingsSavedTickProvider, (previous, next) {
      if (previous == next) return;

      flashToast(isError: false);
    });

    ref.listen(settingsSaveFailedTickProvider, (previous, next) {
      if (previous == next) return;

      flashToast(isError: true);
    });

    return ColoredBox(
      color: Palette.navy1,
      child: Stack(
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final isCompact =
                  _contentWidthOf(context, constraints) <= _compactBreakpoint;

              final nav = SettingsNav(
                selected: section,
                onSelect: (s) => context.go('/settings/${s.slug}'),
                isCompact: isCompact,
              );

              final body = _SectionBody(
                section: section,
                onOpenResponsiblePlay: () => context.go(
                  '/settings/${SettingsSection.responsiblePlay.slug}',
                ),
              );

              // Compact: one page scroll, the strip above the section and
              // scrolling away with it — the mockup turns the sticky off
              // below 860px, and a strip pinned over a phone screen eats the
              // top of it.
              if (isCompact) {
                return SingleChildScrollView(
                  child: PageContent(
                    top: 0,
                    maxWidth: _pageMaxWidth,
                    child: Column(
                      crossAxisAlignment: .stretch,
                      children: [
                        const _Hero(),
                        nav,
                        const SizedBox(height: 18),
                        body,
                      ],
                    ),
                  ),
                );
              }

              // Wide: the section scrolls inside its own column and the
              // sidebar sits outside that scroll view, so it is in reach at
              // every depth of the longest section rather than only at the
              // top. The hero stays with it — the mockup's `top: 84px` lets
              // the hero leave first, but reproducing that needs the hero's
              // height, the sidebar's and the section's measured every frame,
              // and three measurements buy nothing the player can see.
              return PageContent(
                top: 0,
                maxWidth: _pageMaxWidth,
                child: Column(
                  crossAxisAlignment: .stretch,
                  children: [
                    const _Hero(),
                    Expanded(
                      child: Row(
                        crossAxisAlignment: .start,
                        children: [
                          // Scrollable on its own account: eight sections of
                          // sidebar outgrow a short window, and a sidebar
                          // whose last entry cannot be reached is the defect
                          // this layout exists to fix.
                          SizedBox(
                            width: _navWidth,
                            child: SingleChildScrollView(child: nav),
                          ),
                          const SizedBox(width: 22),
                          Expanded(child: SingleChildScrollView(child: body)),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          PositionedDirectional(
            end: 18,
            bottom: 18,
            child: SavedToast(
              isVisible: isToastVisible.value,
              isError: isToastError.value,
            ),
          ),
        ],
      ),
    );
  }
}

/// The page hero: the title plus the autosave sub-line (mockup `.st-hero`).
/// No back-link — back navigation is the browser's Back button on web and the
/// shell AppBar's arrow on mobile/desktop.
class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final t = context.t.settings;

    return Padding(
      padding: const EdgeInsets.only(top: 34, bottom: 22),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Text(t.title, style: AppText.display.copyWith(fontSize: 34)),
          const SizedBox(height: 8),
          Text(
            t.autosaveHint,
            style: AppText.body.copyWith(color: Palette.inkDim),
          ),
        ],
      ),
    );
  }
}

class _SectionBody extends StatelessWidget {
  const _SectionBody({
    required this.section,
    required this.onOpenResponsiblePlay,
  });

  final SettingsSection section;
  final VoidCallback onOpenResponsiblePlay;

  @override
  Widget build(BuildContext context) {
    return switch (section) {
      .profile => const ProfileSection(),
      .game => const GameSection(),
      .privacy => const PrivacySection(),
      .notifications => const NotificationsSection(),
      .payments => PaymentsSection(
        onOpenResponsiblePlay: onOpenResponsiblePlay,
      ),
      .responsiblePlay => const ResponsiblePlaySection(),
      .security => const SecuritySection(),
      .closeAccount => const DangerSection(),
    };
  }
}
