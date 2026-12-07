import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/analytics/analytics.dart';
import 'package:playchess2earn/src/core/analytics/providers/analytics.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/support/providers/support.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/public_links.dart';
import 'package:playchess2earn/src/core/widgets/app_snack.dart';
import 'package:playchess2earn/src/features/kickstarter/application/kickstarter_providers.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/creator_application_validation.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/entities/kickstarter.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/landing_state.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/repositories/kickstarter_repository.dart';
import 'package:playchess2earn/src/features/kickstarter/presentation/kickstarter_format.dart';
import 'package:playchess2earn/src/features/kickstarter/presentation/pages/backers_wall_page.dart';
import 'package:playchess2earn/src/features/kickstarter/presentation/widgets/kickstarter_embed.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens Kickstarter through `/r/{tag}` in a new tab, and counts the click.
Future<void> _openKickstarter(
  WidgetRef ref,
  String? refTag, {
  required String placement,
}) async {
  ref
      .read(analyticsProvider)
      .log(AnalyticsEvent.kickstarterClick(placement: placement));

  await launchUrl(
    Uri.parse(kickstarterOutLink(appOrigin(), refTag)),
    webOnlyWindowName: '_blank',
  );
}

/// A titled card with prose, the landing's basic section.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      spacing: 12,
      children: [
        Text(title, style: AppText.h2),
        child,
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: .start,
          spacing: 8,
          children: [
            Text(title, style: AppText.bodyBold),
            Text(body, style: AppText.bodyDim.copyWith(height: 1.55)),
          ],
        ),
      ),
    );
  }
}

class _Prose extends StatelessWidget {
  const _Prose(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 760),
      child: Text(text, style: AppText.bodyDim.copyWith(height: 1.6)),
    );
  }
}

class ConfirmationNotice extends StatelessWidget {
  const ConfirmationNotice({super.key, required this.isConfirmed});

  final bool isConfirmed;

  @override
  Widget build(BuildContext context) {
    final t = context.t.kickstarter.landing.notify;

    return SurfaceCard(
      borderColor: isConfirmed ? Palette.green : Palette.red,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          isConfirmed ? t.confirmed : t.confirmFailed,
          style: AppText.body,
        ),
      ),
    );
  }
}

/// The hero: the name, one line, a slot for the render or video, the status
/// plate and the button the status calls for.
class LandingHero extends ConsumerWidget {
  const LandingHero({
    super.key,
    required this.campaign,
    required this.refTag,
    required this.subscriberCount,
    required this.onNotify,
  });

  final KickstarterCampaign campaign;
  final String? refTag;
  final int? subscriberCount;
  final VoidCallback onNotify;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kickstarter.landing;
    final state = landingStateFor(campaign);

    return Column(
      crossAxisAlignment: .start,
      spacing: 14,
      children: [
        Container(
          key: E2eKeys.kickstarterBadge,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            border: Border.all(color: Palette.yellow),
            borderRadius: AppRadii.brSm,
          ),
          child: Text(switch (state.badge) {
            .comingSoon => t.badges.comingSoon,
            .live => t.badges.live,
            .funded => t.badges.funded,
            .ended => t.badges.ended,
          }, style: AppText.caption.copyWith(color: Palette.yellow)),
        ),
        Text(t.name, style: AppText.display.copyWith(fontSize: 42)),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Text(t.tagline, style: AppText.bodyDim.copyWith(height: 1.6)),
        ),
        AspectRatio(
          aspectRatio: 16 / 9,
          child: Container(
            alignment: .center,
            decoration: BoxDecoration(
              color: Palette.navy2,
              border: Border.all(color: Palette.line),
              borderRadius: AppRadii.brSm,
            ),
            child: Text(
              t.mediaPlaceholder,
              textAlign: .center,
              style: AppText.bodyDim,
            ),
          ),
        ),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: .center,
          children: [
            GoldButton(
              key: E2eKeys.kickstarterMainAction,
              onPressed: switch (state.action) {
                .notifyMe => onNotify,
                .backOnKickstarter || .viewCampaign => () => unawaited(
                  _openKickstarter(ref, refTag, placement: 'hero'),
                ),
              },
              child: Text(switch (state.action) {
                .notifyMe => t.actions.notifyMe,
                .backOnKickstarter => t.actions.backOnKickstarter,
                .viewCampaign => t.actions.viewCampaign,
              }),
            ),
            if (subscriberCount != null)
              Text(t.subscribers(n: subscriberCount!), style: AppText.caption),
          ],
        ),
      ],
    );
  }
}

class KickstarterEmbedBlock extends StatelessWidget {
  const KickstarterEmbedBlock({super.key, required this.url});

  final String url;

  @override
  Widget build(BuildContext context) => KickstarterEmbed(campaignUrl: url);
}

class WhatItDoesBlock extends StatelessWidget {
  const WhatItDoesBlock({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.kickstarter.landing.what;

    return _Section(
      title: t.title,
      child: AdaptiveColumns(
        minItemWidth: 240,
        maxColumns: 3,
        spacing: 14,
        runSpacing: 14,
        children: [
          _Card(title: '1 · ${t.setupTitle}', body: t.setupBody),
          _Card(title: '2 · ${t.playTitle}', body: t.playBody),
          _Card(title: '3 · ${t.appearTitle}', body: t.appearBody),
        ],
      ),
    );
  }
}

class WhoItIsForBlock extends StatelessWidget {
  const WhoItIsForBlock({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.kickstarter.landing.who;

    return _Section(
      title: t.title,
      child: AdaptiveColumns(
        minItemWidth: 220,
        maxColumns: 4,
        spacing: 14,
        runSpacing: 14,
        children: [
          _Card(title: t.playersTitle, body: t.playersBody),
          _Card(title: t.clubsTitle, body: t.clubsBody),
          _Card(title: t.parentsTitle, body: t.parentsBody),
          _Card(title: t.tournamentsTitle, body: t.tournamentsBody),
        ],
      ),
    );
  }
}

class MissionBlock extends StatelessWidget {
  const MissionBlock({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.kickstarter.landing.mission;

    return _Section(title: t.title, child: _Prose(t.body));
  }
}

class WhyKickstarterBlock extends StatelessWidget {
  const WhyKickstarterBlock({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.kickstarter.landing.whyKickstarter;

    return _Section(title: t.title, child: _Prose(t.body));
  }
}

class StoryBlock extends StatelessWidget {
  const StoryBlock({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.kickstarter.landing.story;

    final entries = [
      (t.y1, t.y1Body),
      (t.y2, t.y2Body),
      (t.y3, t.y3Body),
      (t.y4, t.y4Body),
      (t.y5, t.y5Body),
      (t.y6, t.y6Body),
    ];

    return _Section(
      title: t.title,
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 10,
        children: [
          Text(t.note, style: AppText.caption),
          for (final (year, body) in entries)
            Row(
              crossAxisAlignment: .start,
              spacing: 14,
              children: [
                SizedBox(
                  width: 150,
                  child: Text(
                    year,
                    style: AppText.bodyBold.copyWith(color: Palette.yellow),
                  ),
                ),
                Expanded(child: Text(body, style: AppText.bodyDim)),
              ],
            ),
        ],
      ),
    );
  }
}

class FundsBlock extends StatelessWidget {
  const FundsBlock({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.kickstarter.landing.funds;

    return _Section(
      title: t.title,
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 10,
        children: [
          Text(t.note, style: AppText.caption),
          AdaptiveColumns(
            minItemWidth: 200,
            maxColumns: 3,
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final label in [
                t.manufacturing,
                t.electronics,
                t.software,
                t.certification,
                t.shipping,
                t.fees,
              ])
                _Card(title: t.share, body: label),
            ],
          ),
        ],
      ),
    );
  }
}

class RewardsBlock extends StatelessWidget {
  const RewardsBlock({super.key, required this.tiers});

  final List<KickstarterTier> tiers;

  @override
  Widget build(BuildContext context) {
    final t = context.t.kickstarter.landing.rewards;

    return _Section(
      title: t.title,
      child: tiers.isEmpty
          ? Text(t.empty, style: AppText.bodyDim)
          : AdaptiveColumns(
              minItemWidth: 240,
              maxColumns: 3,
              spacing: 14,
              runSpacing: 14,
              children: [
                for (final tier in tiers)
                  _Card(
                    title: tier.name,
                    body:
                        '${tier.description}\n${t.price}: ${tier.price}\n'
                        '${t.delivery}: ${tier.delivery}',
                  ),
              ],
            ),
    );
  }
}

class RisksBlock extends StatelessWidget {
  const RisksBlock({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.kickstarter.landing.risks;

    return _Section(title: t.title, child: _Prose(t.body));
  }
}

/// "Notify me at launch": an email, a hidden honeypot, and the first-touch
/// creator tag sent along by the use case.
class NotifyBlock extends HookConsumerWidget {
  const NotifyBlock({super.key, required this.campaign});

  final KickstarterCampaign campaign;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kickstarter.landing.notify;
    final email = useTextEditingController();
    final honeypot = useTextEditingController();
    final isBusy = useState(false);
    final isSent = useState(false);
    final failure = useState<String?>(null);

    if (campaign.status != .prelaunch && campaign.status != .unknown) {
      return const SizedBox.shrink();
    }

    Future<void> submit() async {
      if (emailError(email.text) != null) {
        failure.value = t.invalid;

        return;
      }

      isBusy.value = true;
      failure.value = null;

      try {
        await ref
            .read(notifyAtLaunchUseCaseProvider)
            .call(
              email: email.text.trim(),
              honeypot: honeypot.text.isEmpty ? null : honeypot.text,
            );

        ref.read(analyticsProvider).log(AnalyticsEvent.kickstarterNotifySubmit);

        if (context.mounted) isSent.value = true;
      } on KickstarterException catch (e) {
        if (context.mounted) failure.value = e.message;
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    return SurfaceCard(
      borderColor: Palette.yellow,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: isSent.value
            ? Text(
                t.sent,
                key: E2eKeys.kickstarterNotifySent,
                style: AppText.body,
              )
            : Column(
                crossAxisAlignment: .stretch,
                spacing: 12,
                children: [
                  Text(t.title, style: AppText.h3),
                  Text(t.body, style: AppText.bodyDim),
                  TextField(
                    key: E2eKeys.kickstarterNotifyEmail,
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(labelText: t.email),
                  ),
                  Offstage(
                    child: ExcludeSemantics(
                      child: TextField(controller: honeypot),
                    ),
                  ),
                  if (failure.value != null)
                    Text(
                      failure.value!,
                      style: AppText.caption.copyWith(color: Palette.red),
                    ),
                  Align(
                    alignment: .centerLeft,
                    child: GoldButton(
                      key: E2eKeys.kickstarterNotifySubmit,
                      isBusy: isBusy.value,
                      onPressed: isBusy.value ? null : submit,
                      child: Text(t.submit),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// The poll, the progress bar, the Share button and the creator program.
class GetInvolvedBlock extends ConsumerWidget {
  const GetInvolvedBlock({
    super.key,
    required this.campaign,
    required this.poll,
    required this.refTag,
  });

  final KickstarterCampaign campaign;
  final KickstarterPoll? poll;
  final String? refTag;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kickstarter.landing.involved;
    final state = landingStateFor(campaign);
    final progress = progressOf(campaign);

    return _Section(
      title: t.title,
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 14,
        children: [
          if (state.showsProgress && progress != null)
            Column(
              crossAxisAlignment: .stretch,
              spacing: 6,
              children: [
                LinearProgressIndicator(
                  key: E2eKeys.kickstarterProgress,
                  value: progress,
                  minHeight: 10,
                  color: Palette.yellow,
                  backgroundColor: Palette.navy3,
                ),
                Text(
                  t.progress(
                    pledged: formatCents(campaign.pledgedCents ?? 0),
                    goal: formatCents(campaign.goalCents ?? 0),
                  ),
                  style: AppText.caption,
                ),
              ],
            ),
          if (poll != null) _PollCard(poll: poll!),
          const _ShareRow(),
          SurfaceCard(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: .start,
                spacing: 8,
                children: [
                  Text(t.creatorTitle, style: AppText.bodyBold),
                  Text(t.creatorBody, style: AppText.bodyDim),
                  GhostButton(
                    onPressed: () => const CreatorsProgramRoute().go(context),
                    child: Text(t.creatorAction),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PollCard extends HookConsumerWidget {
  const _PollCard({required this.poll});

  final KickstarterPoll poll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kickstarter.landing.involved;
    final current = useState(poll);
    final email = useTextEditingController();
    final isGuest = ref.watch(currentUserProvider).value == null;
    final hasVoted = current.value.myChoice != null;
    final total = current.value.counts.fold(0, (sum, n) => sum + n);

    Future<void> vote(int index) async {
      try {
        final result = await ref
            .read(voteInKickstarterPollUseCaseProvider)
            .call(index, email: isGuest ? email.text.trim() : null);

        // The server keeps the first vote; its own record of it is the truth.
        current.value = result.myChoice == null
            ? result.copyWith(myChoice: index)
            : result;
        ref.read(analyticsProvider).log(AnalyticsEvent.kickstarterVote);
      } on KickstarterException catch (e) {
        if (context.mounted) AppSnack.of(context).error(e.message);
      }
    }

    return SurfaceCard(
      key: E2eKeys.kickstarterPoll,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: 10,
          children: [
            Text(current.value.question, style: AppText.bodyBold),
            if (!current.value.isOpen)
              Text(t.pollClosed, style: AppText.caption),
            if (isGuest && !hasVoted && current.value.isOpen)
              TextField(
                controller: email,
                decoration: InputDecoration(labelText: t.pollEmail),
              ),
            for (final (index, option) in current.value.options.indexed)
              Row(
                spacing: 10,
                children: [
                  Expanded(
                    child: Text(
                      hasVoted && total > 0
                          ? '$option — ${(current.value.counts[index] * 100 / total).round()}%'
                          : option,
                      style: AppText.body.copyWith(
                        color: current.value.myChoice == index
                            ? Palette.yellow
                            : null,
                      ),
                    ),
                  ),
                  if (!hasVoted && current.value.isOpen)
                    GhostButton(
                      onPressed: () => unawaited(vote(index)),
                      child: Text(t.pollVote),
                    ),
                ],
              ),
            if (hasVoted) Text(t.pollThanks, style: AppText.caption),
          ],
        ),
      ),
    );
  }
}

/// A signed-in visitor's personal `/r/{tag}` link, copied; a guest is asked
/// to sign in first.
class _ShareRow extends ConsumerWidget {
  const _ShareRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kickstarter.landing.involved;
    final isGuest = ref.watch(currentUserProvider).value == null;

    Future<void> share() async {
      if (isGuest) {
        const SignInRoute(from: '/kickstarter').go(context);

        return;
      }

      try {
        final link = await ref.read(getShareLinkUseCaseProvider)();

        await Clipboard.setData(ClipboardData(text: link));
        ref.read(analyticsProvider).log(AnalyticsEvent.kickstarterShare);

        if (context.mounted) AppSnack.of(context).confirm(t.shareCopied);
      } on KickstarterException catch (e) {
        if (context.mounted) AppSnack.of(context).error(e.message);
      }
    }

    return Align(
      alignment: .centerLeft,
      child: GhostButton(
        key: E2eKeys.kickstarterShare,
        onPressed: () => unawaited(share()),
        child: Text(isGuest ? t.shareSignIn : t.share),
      ),
    );
  }
}

/// The first names on the backers wall, and the way to all of them (EG-877).
class BackersSection extends ConsumerWidget {
  const BackersSection({super.key, required this.campaign});

  final KickstarterCampaign campaign;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kickstarter.backers;
    final wall = ref.watch(backersWallProvider());
    final count = campaign.backersCount;

    return _Section(
      title: t.title,
      child: Column(
        key: E2eKeys.kickstarterBackersSection,
        crossAxisAlignment: .stretch,
        spacing: 12,
        children: [
          if (count != null && count > 0)
            Text(t.count(n: count), style: AppText.bodyBold),
          switch (wall) {
            AsyncData(:final value) => BackersWallList(wall: value, limit: 12),
            _ => Text(t.empty, style: AppText.bodyDim),
          },
          Align(
            alignment: .centerLeft,
            child: GhostButton(
              onPressed: () => const BackersWallRoute().go(context),
              child: Text(t.seeAll),
            ),
          ),
        ],
      ),
    );
  }
}

class FaqBlock extends StatelessWidget {
  const FaqBlock({super.key, required this.faq});

  final List<KickstarterFaqItem> faq;

  @override
  Widget build(BuildContext context) {
    final t = context.t.kickstarter.landing.faq;

    return _Section(
      title: t.title,
      child: faq.isEmpty
          ? Text(t.empty, style: AppText.bodyDim)
          : Column(
              crossAxisAlignment: .stretch,
              children: [for (final item in faq) _FaqItem(item: item)],
            ),
    );
  }
}

/// One question, its answer opened by a tap on it.
class _FaqItem extends HookWidget {
  const _FaqItem({required this.item});

  final KickstarterFaqItem item;

  @override
  Widget build(BuildContext context) {
    final isOpen = useState(false);

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        GestureDetector(
          behavior: .opaque,
          onTap: () => isOpen.value = !isOpen.value,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Expanded(child: Text(item.question, style: AppText.bodyBold)),
                Icon(isOpen.value ? Icons.expand_less : Icons.expand_more),
              ],
            ),
          ),
        ),
        if (isOpen.value)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(item.answer, style: AppText.bodyDim),
          ),
        const Divider(height: 1, color: Palette.line),
      ],
    );
  }
}

class ContactBlock extends ConsumerWidget {
  const ContactBlock({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kickstarter.landing.contact;

    return SurfaceCard(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: .start,
          spacing: 8,
          children: [
            Text(t.title, style: AppText.bodyBold),
            SelectableText(t.body, style: AppText.bodyDim),
            GhostButton(
              onPressed: () => unawaited(
                ref
                    .read(supportContactProvider)
                    .contact(subject: 'PlayInChess Board'),
              ),
              child: Text(t.chat),
            ),
          ],
        ),
      ),
    );
  }
}
