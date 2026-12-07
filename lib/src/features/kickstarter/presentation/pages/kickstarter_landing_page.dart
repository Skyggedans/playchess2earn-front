import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/analytics/analytics.dart';
import 'package:playchess2earn/src/core/analytics/providers/analytics.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/kickstarter/application/kickstarter_providers.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/entities/kickstarter.dart';
import 'package:playchess2earn/src/features/kickstarter/presentation/blocks/landing_blocks.dart';

/// The PlayInChess Board's Kickstarter landing (`/kickstarter`, EG-876).
///
/// It follows the campaign's status as the admin set it, keeps the creator
/// tag a visitor arrived with (`?ref=`, first touch, 30 days) for every link
/// to Kickstarter and for the launch alert, and confirms a launch alert's
/// mailed link (`?confirm=`). No stakes, no money rewards: the board records,
/// analyses and shares games.
class KickstarterLandingPage extends HookConsumerWidget {
  const KickstarterLandingPage({super.key, this._refTag, this._confirmToken});

  final String? _refTag;
  final String? _confirmToken;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kickstarter.landing;
    final landing = ref.watch(kickstarterLandingProvider);
    final storedRef = useState<String?>(null);
    final confirmation = useState<bool?>(null);
    final notifyKey = useMemoized(GlobalKey.new);

    useEffect(() {
      final store = ref.read(kickstarterRefLocalDataSourceProvider);
      final now = DateTime.now().toUtc();

      unawaited(
        store.remember(_refTag, now: now).then((_) async {
          final tag = await store.current(now: now);

          storedRef.value = tag;
          ref
              .read(analyticsProvider)
              .log(AnalyticsEvent.kickstarterView(refTag: tag));
        }),
      );

      final token = _confirmToken;

      if (token != null && token.isNotEmpty) {
        ref
            .read(confirmLaunchSubscriptionUseCaseProvider)(token)
            .then(
              (_) => confirmation.value = true,
              onError: (Object _) => confirmation.value = false,
            );
      }

      return null;
    }, const []);

    return ColoredBox(
      key: E2eKeys.kickstarterLanding,
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: PageContent(
          maxWidth: 1080,
          child: switch (landing) {
            AsyncData(:final value) => _Sections(
              landing: value,
              refTag: storedRef.value,
              confirmation: confirmation.value,
              notifyKey: notifyKey,
            ),
            AsyncError() => PfError(
              t.loadError,
              onRetry: () => ref.invalidate(kickstarterLandingProvider),
            ),
            _ => const PfSpinner(),
          },
        ),
      ),
    );
  }
}

class _Sections extends StatelessWidget {
  const _Sections({
    required this.landing,
    required this.refTag,
    required this.confirmation,
    required this.notifyKey,
  });

  final KickstarterLanding landing;
  final String? refTag;
  final bool? confirmation;
  final GlobalKey notifyKey;

  @override
  Widget build(BuildContext context) {
    void toNotify() {
      final target = notifyKey.currentContext;

      if (target != null) Scrollable.ensureVisible(target);
    }

    return Column(
      crossAxisAlignment: .stretch,
      spacing: 28,
      children: [
        if (confirmation != null)
          ConfirmationNotice(isConfirmed: confirmation!),
        LandingHero(
          campaign: landing.campaign,
          refTag: refTag,
          subscriberCount: landing.subscriberCount,
          onNotify: toNotify,
        ),
        if (landing.campaign.isEmbedEnabled == true &&
            landing.campaign.kickstarterUrl != null)
          KickstarterEmbedBlock(url: landing.campaign.kickstarterUrl!),
        const WhatItDoesBlock(),
        const WhoItIsForBlock(),
        const MissionBlock(),
        const WhyKickstarterBlock(),
        const StoryBlock(),
        const FundsBlock(),
        RewardsBlock(tiers: landing.tiers),
        const RisksBlock(),
        NotifyBlock(key: notifyKey, campaign: landing.campaign),
        GetInvolvedBlock(
          campaign: landing.campaign,
          poll: landing.poll,
          refTag: refTag,
        ),
        BackersSection(campaign: landing.campaign),
        FaqBlock(faq: landing.faq),
        const ContactBlock(),
      ],
    );
  }
}
