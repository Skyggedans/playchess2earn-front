import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/integration/providers.dart';
import 'package:playchess2earn/src/features/sponsor/integration/sponsor_beacon_adapter.dart';
import 'package:playchess2earn/src/features/sponsor/integration/widgets.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';

/// The brand's card in the rail, next to the chat.
///
/// The header already names the sponsor in passing; this is the placement the
/// design sells — a card of the brand's own, in the brand's own accent, with
/// the way through to its page. It is the second of the two surfaces a
/// sponsorship actually buys on an event, and the reason the pre-flight's
/// visibility map can claim more than a badge.
///
/// A credit-only sponsor — a name the organizer typed, with no account here —
/// gets the card and no link. The distinction is the whole point: money came
/// from one and not the other, and a link leading nowhere would blur it.
class TournamentSponsorBlock extends ConsumerWidget {
  const TournamentSponsorBlock({super.key, required this._tournament});

  final Tournament _tournament;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.sponsorCard;
    final name = _tournament.sponsorName;

    if (name == null) return const SizedBox.shrink();

    final accent = sponsorAccent(_tournament.sponsorAccent);
    final slug = _tournament.sponsorSlug;
    final about = _tournament.sponsorAbout;
    final boost = _tournament.prize.sponsorBoost;

    // A failed or pending read draws no line: the card is the placement, and
    // the payouts are a bonus claim that must not be guessed at.
    final payouts = ref
        .watch(missionPayoutSummaryProvider(_tournament.id))
        .value;

    final card = SurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(t.title.toUpperCase(), style: AppText.label),
              ),
              Pill(child: Text(context.t.tournaments.row.sponsored)),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            name.toUpperCase(),
            style: AppText.h3.copyWith(color: accent, letterSpacing: 1.6),
          ),
          // The storyboard's two lines under the wordmark: the brand in its
          // own words, cut rather than allowed to push the money line away.
          if (about != null) ...[
            const SizedBox(height: 8),
            Text(
              about,
              style: AppText.caption.copyWith(color: Palette.ink),
              maxLines: 2,
              overflow: .ellipsis,
            ),
          ],
          const SizedBox(height: 10),
          Text(
            boost > 0 ? t.adds(amount: formatMoney(boost)) : t.creditOnly,
            style: AppText.caption,
          ),
          if (payouts != null && (payouts.paidTotal > 0 || payouts.isClosed))
            _SponsorPayouts(payouts),
          if (slug != null) ...[
            const SizedBox(height: 14),
            Align(
              alignment: .centerLeft,
              child: Text(
                t.about,
                style: AppText.captionStrong.copyWith(color: accent),
              ),
            ),
          ],
        ],
      ),
    );

    if (slug == null) return card;

    return SponsorImpression(
      brand: slug,
      placement: .tournamentCard,
      child: InkWell(
        borderRadius: AppRadii.brLg,
        onTap: () {
          reportSponsorClick(context, slug, .tournamentCard);
          SponsorRoute(slug).go(context);
        },
        child: card,
      ),
    );
  }
}

/// What the event's missions have paid, in the sponsor's card.
///
/// Drawn only once there is something true to say — money paid, or a campaign
/// that has ended — so the card never advertises a row of zeros. The caption
/// keeps the figure honest: it covers this event's missions, not the brand's
/// whole programme.
class _SponsorPayouts extends StatelessWidget {
  const _SponsorPayouts(this._summary);

  final MissionPayoutSummary _summary;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.sponsorCard;
    final paidTotal = formatSponsorMoney(_summary.paidTotal);
    final players = formatSponsorCount(_summary.players);

    return Padding(
      key: E2eKeys.tournamentSponsorPayouts,
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(
            _summary.isClosed
                ? t.payoutsClosed(paidTotal: paidTotal, players: players)
                : t.payoutsOpen(
                    paidToday: formatSponsorMoney(_summary.paidToday),
                    paidTotal: paidTotal,
                    players: players,
                  ),
            style: AppText.caption.copyWith(color: Palette.ink),
          ),
          const SizedBox(height: 2),
          Text(t.payoutsCaption, style: AppText.caption),
        ],
      ),
    );
  }
}
