import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/fair_play/integration/widgets.dart';
import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:playchess2earn/src/features/settings/domain/entities/user_settings.dart';
import 'package:playchess2earn/src/features/settings/domain/enums/settings_enums.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/blocked_players_card.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_card.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_segmented.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_status_cards.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_toggle.dart';
import 'package:playchess2earn/src/features/sponsor/integration/blocks.dart';

/// Settings → Privacy: who can challenge/message the user, online-status
/// visibility, public-profile ratings, whether a promotion's winners feed
/// names them, and the consents the player gave — to the fair-play checks of
/// paid modes and to brands.
class PrivacySection extends ConsumerWidget {
  const PrivacySection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.settings.privacy;

    final audiences = [
      (AudiencePolicy.everyone, t.audience.everyone),
      (AudiencePolicy.friends, t.audience.friends),
      (AudiencePolicy.nobody, t.audience.nobody),
    ];

    void save(UserSettings next) =>
        ref.read(userSettingsProvider.notifier).save(next);

    // The sponsor block sits beside the settings card rather than inside it:
    // a consent is not a preference. It is a record of something a person
    // agreed to, and it has to stay readable even while the settings call is
    // failing.
    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        ref
            .watch(userSettingsProvider)
            .when(
              data: (settings) => SettingsCard(
                title: t.title,
                children: [
                  SettingsRow(
                    label: t.challenge,
                    description: t.challengeDesc,
                    control: SettingsSegmented(
                      options: audiences,
                      selected: settings.challengePolicy,
                      onSelect: (v) =>
                          save(settings.copyWith(challengePolicy: v)),
                    ),
                  ),
                  SettingsRow(
                    label: t.message,
                    control: SettingsSegmented(
                      options: audiences,
                      selected: settings.messagePolicy,
                      onSelect: (v) =>
                          save(settings.copyWith(messagePolicy: v)),
                    ),
                  ),
                  SettingsRow(
                    label: t.online,
                    description: t.onlineDesc,
                    control: SettingsSegmented(
                      options: audiences,
                      selected: settings.onlineVisibility,
                      onSelect: (v) =>
                          save(settings.copyWith(onlineVisibility: v)),
                    ),
                  ),
                  SettingsRow(
                    label: t.showRatings,
                    description: t.showRatingsDesc,
                    control: SettingsToggle(
                      isOn: settings.showRatings,
                      onChanged: (v) => save(settings.copyWith(showRatings: v)),
                    ),
                  ),
                  SettingsRow(
                    label: t.showInPromoWinners,
                    description: t.showInPromoWinnersDesc,
                    hasDivider: false,
                    control: SettingsToggle(
                      key: E2eKeys.settingsShowInPromoWinners,
                      isOn: settings.isShownInPromoWinners,
                      onChanged: (v) =>
                          save(settings.copyWith(isShownInPromoWinners: v)),
                    ),
                  ),
                ],
              ),
              loading: () => const SettingsLoadingCard(),
              error: (_, _) => const SettingsErrorCard(),
            ),
        const SizedBox(height: 18),
        const BlockedPlayersCard(),
        const SizedBox(height: 18),
        const FairPlayConsentCard(),
        const SizedBox(height: 18),
        const SponsorConsentsBlock(),
      ],
    );
  }
}
