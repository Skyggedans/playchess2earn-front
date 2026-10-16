import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/campaign_figure.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/sponsor_event_row.dart';

/// One tournament a campaign paid for.
///
/// The identity half is [SponsorEventRow], the same row the public brand page
/// draws. The money half is the campaign's own — promised, paid, came back —
/// and not the event's prize pool, which is a different number about a
/// different thing and would be the easy mistake here.
///
/// An event whose tournament is gone still renders: what the brand was charged
/// happened, and hiding the row would lose it.
class CampaignEventRow extends StatelessWidget {
  const CampaignEventRow({
    super.key,
    required this._event,
    required this._onOpen,
    this._onRemove,
  });

  final SponsorCampaignEvent _event;
  final VoidCallback _onOpen;

  /// Takes the event out of the campaign. Null where it cannot be taken out.
  final VoidCallback? _onRemove;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.brand.campaigns.detail;
    final tournament = _event.tournament;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Palette.navy2,
        border: Border.all(color: Palette.line),
        borderRadius: AppRadii.brMd,
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          if (tournament == null)
            _Gone(tournamentId: _event.tournamentId)
          else
            SponsorEventRow(
              event: tournament,
              tone: _toneFor(tournament.status),
              onTap: _onOpen,
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 14),
            child: Row(
              children: [
                Expanded(
                  child: CampaignFigure(
                    label: t.promised,
                    amount: _event.boost,
                  ),
                ),
                Expanded(
                  child: CampaignFigure(
                    label: t.paid,
                    amount: _event.paidAmount,
                    tone: Palette.green,
                  ),
                ),
                Expanded(
                  child: CampaignFigure(
                    label: t.returned,
                    amount: _event.refundedAmount,
                  ),
                ),
                Pill(
                  foreground: _event.isSettled ? null : Palette.inkFaint,
                  child: Text(_event.isSettled ? t.settledChip : t.runningChip),
                ),
              ],
            ),
          ),
          if (_onRemove != null)
            Align(
              alignment: .centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 10, bottom: 6),
                child: TextButton(
                  key: E2eKeys.campaignEventRemove(_event.tournamentId),
                  onPressed: _onRemove,
                  child: Text(t.removeEvent),
                ),
              ),
            ),
        ],
      ),
    );
  }

  static SponsorEventTone _toneFor(SponsorEventStatus status) =>
      switch (status) {
        .running || .finishing => .live,
        .scheduled => .upcoming,
        .completed || .canceled || .unknown => .past,
      };
}

/// A tournament that is no longer on the platform.
class _Gone extends StatelessWidget {
  const _Gone({required this.tournamentId});

  final String tournamentId;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.brand.campaigns.detail;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Text(t.goneTitle(id: tournamentId), style: AppText.bodyStrong),
          const SizedBox(height: 2),
          Text(t.goneBody, style: AppText.captionFaint),
        ],
      ),
    );
  }
}
