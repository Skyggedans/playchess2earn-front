import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/features/kickstarter/presentation/widgets/admin/admin_backers_tab.dart';
import 'package:playchess2earn/src/features/kickstarter/presentation/widgets/admin/admin_campaign_tab.dart';
import 'package:playchess2earn/src/features/kickstarter/presentation/widgets/admin/admin_creators_tab.dart';
import 'package:playchess2earn/src/features/kickstarter/presentation/widgets/admin/admin_funnel_tab.dart';
import 'package:playchess2earn/src/features/kickstarter/presentation/widgets/admin/admin_landing_tab.dart';
import 'package:playchess2earn/src/features/kickstarter/presentation/widgets/admin/admin_payouts_tab.dart';
import 'package:playchess2earn/src/features/kickstarter/presentation/widgets/admin/admin_results_tab.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/integration/pages.dart';

enum _Tab { creators, funnel, results, payouts, backers, landing, campaign }

/// The Kickstarter campaign's admin (`/admin/kickstarter`, EG-874, EG-875):
/// creator applications, the referral funnel, Kickstarter's results, the
/// creator pool and its payouts, and the campaign's own settings. Anyone who
/// is not an administrator gets the not-found page, as on every admin page.
class AdminKickstarterPage extends HookConsumerWidget {
  const AdminKickstarterPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kickstarter.admin;
    final user = ref.watch(currentUserProvider);
    final tab = useState(_Tab.creators);

    if (user.isLoading) return const Center(child: CircularProgressIndicator());

    if (user.value?.isAdmin != true) return const NotFoundPage();

    return ColoredBox(
      key: E2eKeys.adminKickstarter,
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: PageContent(
          child: Column(
            crossAxisAlignment: .stretch,
            spacing: 16,
            children: [
              Text(t.title, style: AppText.h2),
              Text(t.subtitle, style: AppText.bodyDim),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final value in _Tab.values)
                    AppFilterChip(
                      label: switch (value) {
                        .creators => t.tabs.creators,
                        .funnel => t.tabs.funnel,
                        .results => t.tabs.results,
                        .payouts => t.tabs.payouts,
                        .backers => t.tabs.backers,
                        .landing => t.tabs.landing,
                        .campaign => t.tabs.campaign,
                      },
                      selected: tab.value == value,
                      onTap: () => tab.value = value,
                    ),
                ],
              ),
              switch (tab.value) {
                .creators => const AdminCreatorsTab(),
                .funnel => const AdminFunnelTab(),
                .results => const AdminResultsTab(),
                .payouts => const AdminPayoutsTab(),
                .backers => const AdminBackersTab(),
                .landing => const AdminLandingTab(),
                .campaign => const AdminCampaignTab(),
              },
            ],
          ),
        ),
      ),
    );
  }
}
