import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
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
const double _compactBreakpoint = 860;

/// How long the "Saved" toast stays visible after an autosave.
const Duration _toastDuration = Duration(milliseconds: 1800);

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
    final toastTimer = useRef<Timer?>(null);

    useEffect(
      () =>
          () => toastTimer.value?.cancel(),
      const [],
    );

    ref.listen(settingsSavedTickProvider, (previous, next) {
      if (previous == next) return;

      isToastVisible.value = true;
      toastTimer.value?.cancel();
      toastTimer.value = Timer(_toastDuration, () {
        isToastVisible.value = false;
      });
    });

    return ColoredBox(
      color: Palette.navy1,
      child: Stack(
        children: [
          SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _pageMaxWidth),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppLayout.contentSidePadding,
                    0,
                    AppLayout.contentSidePadding,
                    AppLayout.contentBottomPadding,
                  ),
                  child: Column(
                    crossAxisAlignment: .stretch,
                    children: [
                      const _Hero(),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isCompact =
                              constraints.maxWidth <= _compactBreakpoint;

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

                          if (isCompact) {
                            return Column(
                              crossAxisAlignment: .stretch,
                              children: [nav, const SizedBox(height: 18), body],
                            );
                          }

                          return Row(
                            crossAxisAlignment: .start,
                            children: [
                              SizedBox(width: _navWidth, child: nav),
                              const SizedBox(width: 22),
                              Expanded(child: body),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            right: 18,
            bottom: 18,
            child: SavedToast(isVisible: isToastVisible.value),
          ),
        ],
      ),
    );
  }
}

/// The page hero: the title plus the back-link / autosave sub-line
/// (mockup `.st-hero`).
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
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              GestureDetector(
                onTap: () => context.go('/@me'),
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: Text(
                    t.backToProfile,
                    style: AppText.bodyStrong.copyWith(color: Palette.yellow),
                  ),
                ),
              ),
              Text('·', style: AppText.body.copyWith(color: Palette.inkFaint)),
              Text(
                t.autosaveHint,
                style: AppText.body.copyWith(color: Palette.inkDim),
              ),
            ],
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
