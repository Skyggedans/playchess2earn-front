import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/dialogs/campaign_edit_dialog.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_labels.dart';

/// What a brand can still do about a campaign, and why it cannot.
///
/// The refusals come from the server as typed blockers rather than as a 409
/// after the click, so a button that cannot work is disabled with the reason
/// under it. The client owns the sentence; the server owns the rule.
///
/// One widget for the detail screen and nothing else duplicating it: Launch and
/// Close move money, and two copies of "may I" is how they come to disagree.
class CampaignActionsBlock extends HookConsumerWidget {
  const CampaignActionsBlock({
    super.key,
    required this._slug,
    required this._campaign,
    required this._canSpend,
  });

  final String _slug;
  final SponsorCampaign _campaign;
  final bool _canSpend;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.brand.campaigns;
    final isBusy = useState(false);
    final error = useState<String?>(null);

    // Only a role that may commit the brand's money may spend it. The server
    // refuses the rest, and offering the button walks them into that refusal.
    if (!_canSpend) return const SizedBox.shrink();

    Future<void> run(Future<SponsorCampaign> Function() action) async {
      if (isBusy.value) return;

      isBusy.value = true;
      error.value = null;

      try {
        await action();

        ref.invalidate(brandCampaignsProvider(_slug));
        ref.invalidate(brandCampaignProvider(_slug, _campaign.id));
      } catch (_) {
        error.value = t.actionFailed;
      } finally {
        isBusy.value = false;
      }
    }

    // The package's floor joins the sentence about it. The list is the
    // server's present word, so a package it no longer carries leaves the
    // sentence without a figure rather than with a stale one.
    final minimum = packageById(
      ref.watch(sponsorPackagesProvider).value,
      _campaign.packageId,
    )?.minBudget;

    final launchBlocker = _campaign.launchBlockers.firstOrNull;
    final closeBlocker = _campaign.closeBlockers.firstOrNull;
    final message = error.value;

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            if (_campaign.status.isEditable) ...[
              GoldButton(
                onPressed: isBusy.value || launchBlocker != null
                    ? null
                    : () => run(
                        () => ref.read(launchCampaignUseCaseProvider)(
                          _slug,
                          _campaign.id,
                        ),
                      ),
                child: Text(t.launch),
              ),
              GhostButton(
                onPressed: isBusy.value
                    ? null
                    : () => showCampaignEditDialog(
                        context,
                        slug: _slug,
                        campaign: _campaign,
                      ),
                child: Text(t.edit),
              ),
            ],
            if (_campaign.status.takesEvents)
              GoldButton(
                onPressed: () => BrandLaunchRoute(
                  _slug,
                  campaign: '${_campaign.id}',
                ).go(context),
                child: Text(t.detail.launchHere),
              ),
            if (!_campaign.status.isTerminal)
              GhostButton(
                onPressed: isBusy.value || closeBlocker != null
                    ? null
                    : () => run(
                        () => ref.read(cancelCampaignUseCaseProvider)(
                          _slug,
                          _campaign.id,
                        ),
                      ),
                child: Text(t.close),
              ),
          ],
        ),
        for (final blocker in _reasons(launchBlocker, closeBlocker)) ...[
          const SizedBox(height: 8),
          // Nobody to bill is the one reason the owner can fix from another
          // screen, so it leads there instead of just stating the problem.
          if (blocker == .noBillingMember)
            Align(
              alignment: .centerLeft,
              child: TextButton(
                onPressed: () => BrandRoute(_slug, focus: 'team').go(context),
                child: Text(t.blocked.noBillingMemberLink),
              ),
            )
          else
            Text(
              blockerLabel(
                context,
                blocker,
                event: _blockingEventName(),
                minimum: minimum,
              ),
              style: AppText.captionFaint,
            ),
        ],
        if (message != null) ...[
          const SizedBox(height: 10),
          Text(message, style: AppText.caption.copyWith(color: Palette.red)),
        ],
      ],
    );
  }

  /// The reasons worth printing: one per disabled button, and never the same
  /// sentence twice when both are blocked by the same thing.
  List<CampaignBlocker> _reasons(
    CampaignBlocker? launch,
    CampaignBlocker? close,
  ) {
    final shown = <CampaignBlocker>{};

    if (_campaign.status.isEditable && launch != null) shown.add(launch);

    if (!_campaign.status.isTerminal && close != null) shown.add(close);

    return shown.toList();
  }

  /// The tournament holding a close up, when there is exactly one worth naming.
  String? _blockingEventName() {
    final id = _campaign.blockingTournamentIds.firstOrNull;

    if (id == null) return null;

    return _campaign.events
        .where((event) => event.tournamentId == id)
        .map((event) => event.tournament?.name)
        .firstOrNull;
  }
}
