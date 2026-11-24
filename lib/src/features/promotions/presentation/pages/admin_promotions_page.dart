import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/promotions/application/promotions_providers.dart';
import 'package:playchess2earn/src/features/promotions/domain/entities/admin_promotion.dart';
import 'package:playchess2earn/src/features/promotions/domain/enums/promotion_enums.dart';
import 'package:playchess2earn/src/features/promotions/presentation/promotion_format.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/integration/pages.dart';

/// `/admin/promotions` (EG-815): every campaign with its status, period and
/// budget; a draft is edited and activated here, an active one closed, and
/// any one's stats opened in place.
///
/// For administrators only, and it says so by not existing for anyone else.
/// The server refuses every other caller regardless.
class AdminPromotionsPage extends ConsumerWidget {
  const AdminPromotionsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);

    if (user.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (user.value?.isAdmin != true) return const NotFoundPage();

    return const _CampaignList();
  }
}

class _CampaignList extends ConsumerWidget {
  const _CampaignList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.promotions.admin;
    final campaigns = ref.watch(adminPromotionsProvider);

    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: PageContent(
          child: Column(
            crossAxisAlignment: .stretch,
            spacing: 16,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: .center,
                alignment: .spaceBetween,
                children: [
                  Text(t.title, style: AppText.h2),
                  GoldButton(
                    key: E2eKeys.adminPromotionNew,
                    onPressed: () => const AdminPromotionNewRoute().go(context),
                    child: Text(t.newCampaign),
                  ),
                ],
              ),
              Text(t.subtitle, style: AppText.bodyDim),
              switch (campaigns) {
                AsyncValue(:final value?) when value.isEmpty => EmptyState.line(
                  t.empty,
                ),
                AsyncValue(:final value?) => Column(
                  crossAxisAlignment: .stretch,
                  spacing: 14,
                  children: [
                    for (final campaign in value)
                      _CampaignTile(campaign: campaign),
                  ],
                ),
                AsyncError() => PfError(
                  t.loadFailed,
                  onRetry: () => ref.invalidate(adminPromotionsProvider),
                ),
                _ => const Center(child: PfSpinner()),
              },
            ],
          ),
        ),
      ),
    );
  }
}

/// The word and colour of a campaign status.
(String, Color) _statusLabel(BuildContext context, PromotionCampaignStatus s) {
  final t = context.t.promotions.admin.status;

  return switch (s) {
    .draft => (t.draft, Palette.inkDim),
    .active => (t.active, Palette.green),
    .closed => (t.closed, Palette.inkFaint),
    .unknown => (t.unknown, Palette.inkFaint),
  };
}

class _CampaignTile extends HookConsumerWidget {
  const _CampaignTile({required this._campaign});

  final AdminPromotionCampaign _campaign;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.promotions.admin;
    final isStatsOpen = useState(false);
    final isBusy = useState(false);
    final failure = useState<String?>(null);
    final id = _campaign.id;
    final (status, color) = _statusLabel(context, _campaign.status);

    Future<void> act({
      required String title,
      required String body,
      required Future<Object?> Function() call,
    }) async {
      final isConfirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(t.cancel),
            ),
            GoldButton(
              key: const ValueKey('admin-promotion-confirm'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(title),
            ),
          ],
        ),
      );

      if (!(isConfirmed ?? false) || !context.mounted) return;

      isBusy.value = true;
      failure.value = null;

      try {
        await call();
        ref.invalidate(adminPromotionsProvider);
      } on PromotionAdminException catch (error) {
        if (!context.mounted) return;

        failure.value = error.message == null
            ? t.actionFailedGeneric
            : t.actionFailed(reason: error.message!);
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    return PfCard(
      key: ValueKey('admin-promotion-$id'),
      titleWidget: Row(
        spacing: 10,
        children: [
          Expanded(
            child: Text(
              _campaign.name,
              style: AppText.h3.copyWith(fontSize: 17),
              maxLines: 1,
              overflow: .ellipsis,
            ),
          ),
          Text(status, style: AppText.captionStrong.copyWith(color: color)),
        ],
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 10,
        children: [
          Text(
            periodRange(context, _campaign.startsAt, _campaign.endsAt),
            style: AppText.caption.copyWith(color: Palette.inkDim),
          ),
          Text(
            t.budget(
              used: promotionAmount(_campaign.budgetUsedUsd),
              total: promotionAmount(_campaign.budgetUsd),
            ),
            style: AppText.caption,
          ),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              GhostButton(
                key: E2eKeys.adminPromotionEdit(id),
                onPressed: () => AdminPromotionEditRoute(id).go(context),
                child: Text(_campaign.status == .draft ? t.edit : t.view),
              ),
              if (_campaign.status == .draft)
                GoldButton(
                  key: E2eKeys.adminPromotionActivate(id),
                  isBusy: isBusy.value,
                  onPressed: isBusy.value
                      ? null
                      : () => act(
                          title: t.confirmActivateTitle,
                          body: t.confirmActivateBody,
                          call: () =>
                              ref.read(activatePromotionUseCaseProvider)(id),
                        ),
                  child: Text(t.activate),
                ),
              if (_campaign.status == .active)
                GhostButton(
                  key: E2eKeys.adminPromotionClose(id),
                  onPressed: isBusy.value
                      ? null
                      : () => act(
                          title: t.confirmCloseTitle,
                          body: t.confirmCloseBody,
                          call: () =>
                              ref.read(closePromotionUseCaseProvider)(id),
                        ),
                  child: Text(t.close),
                ),
              GhostButton(
                key: E2eKeys.adminPromotionStats(id),
                onPressed: () => isStatsOpen.value = !isStatsOpen.value,
                child: Text(isStatsOpen.value ? t.hideStats : t.stats),
              ),
            ],
          ),
          if (failure.value case final message?)
            Text(
              message,
              style: AppText.caption.copyWith(color: Palette.caution),
            ),
          if (isStatsOpen.value) _StatsView(campaignId: id),
        ],
      ),
    );
  }
}

class _StatsView extends ConsumerWidget {
  const _StatsView({required this._campaignId});

  final int _campaignId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(adminPromotionStatsProvider(_campaignId));

    return switch (stats) {
      AsyncValue(:final value?) => _StatsBody(stats: value),
      AsyncError() => PfError(
        context.t.promotions.admin.loadFailed,
        onRetry: () => ref.invalidate(adminPromotionStatsProvider(_campaignId)),
      ),
      _ => const Center(child: PfSpinner()),
    };
  }
}

class _StatsBody extends StatelessWidget {
  const _StatsBody({required this._stats});

  final PromotionStats _stats;

  @override
  Widget build(BuildContext context) {
    final t = context.t.promotions.admin.statsView;
    final head = AppText.captionStrong.copyWith(color: Palette.inkDim);

    final figures = [
      (t.budgetUsed, promotionAmount(_stats.budgetUsedUsd)),
      (t.budgetLeft, promotionAmount(_stats.budgetLeftUsd)),
      (t.participants, '${_stats.participants}'),
      (t.attempts, '${_stats.attemptsStarted}'),
      (t.inProgress, '${_stats.attemptsInProgress}'),
      (t.captured, '${_stats.attemptsCaptured}'),
      (t.promoted, '${_stats.attemptsPromoted}'),
    ];

    return Column(
      key: const ValueKey('admin-promotion-stats'),
      crossAxisAlignment: .stretch,
      spacing: 12,
      children: [
        Wrap(
          spacing: 18,
          runSpacing: 8,
          children: [
            for (final (label, value) in figures)
              Column(
                crossAxisAlignment: .start,
                children: [
                  Text(label, style: head),
                  Text(value, style: AppText.bodyBold),
                ],
              ),
          ],
        ),
        SingleChildScrollView(
          scrollDirection: .horizontal,
          child: Table(
            defaultColumnWidth: const IntrinsicColumnWidth(),
            children: [
              TableRow(
                children: [
                  for (final label in [
                    t.tier,
                    t.cap,
                    t.cash,
                    t.credits,
                    t.trophies,
                    t.fallbacks,
                    t.paid,
                  ])
                    _StatCell(label, style: head),
                ],
              ),
              for (final tier in _stats.tiers)
                TableRow(
                  children: [
                    _StatCell(tierLabel(context, tier.tier)),
                    _StatCell(tier.issueCap?.toString() ?? '—'),
                    _StatCell('${tier.issuedCash}'),
                    _StatCell('${tier.issuedCredits} (${tier.creditsGranted})'),
                    _StatCell('${tier.issuedTrophy}'),
                    _StatCell('${tier.fallbacks}'),
                    _StatCell(promotionAmount(tier.paidUsd)),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell(this._text, {this._style});

  final String _text;
  final TextStyle? _style;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
      child: Text(_text, style: _style ?? AppText.caption),
    );
  }
}
