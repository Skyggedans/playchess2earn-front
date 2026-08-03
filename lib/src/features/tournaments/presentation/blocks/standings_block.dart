import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/my_rank_strip.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/standings_row.dart';
import 'package:playchess2earn/src/features/user/integration/navigation.dart';

/// The field, with the prize ladder folded into it.
///
/// Prizes live inside the standings rather than in a card of their own: what a
/// player wants to know is not "what does this pay" but "what does *my row*
/// pay", and the prize-zone divider answers that in place.
class StandingsBlock extends ConsumerWidget {
  const StandingsBlock({super.key, required this._tournament, this._page = 0});

  final Tournament _tournament;
  final int _page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.standings;
    final standings = ref.watch(
      tournamentStandingsProvider(_tournament.id, _page),
    );

    final isUpcoming = _tournament.status == .scheduled;

    return SurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              Text(
                isUpcoming ? t.playersTitle : t.standingsTitle,
                style: AppText.h3,
              ),
              const Spacer(),
              Pill(
                child: Text(switch (_tournament.status) {
                  .completed => t.finalLabel,
                  .running || .finishing => t.live,
                  _ => t.field(
                    taken: _tournament.playerCount,
                    cap: _tournament.maxPlayers,
                  ),
                }),
              ),
            ],
          ),
          if (_tournament.prize.places.isNotEmpty) ...[
            const SizedBox(height: 14),
            _PrizeZoneStrip(prize: _tournament.prize),
          ],
          if (_tournament.me != null) ...[
            const SizedBox(height: 14),
            MyRankStrip(tournament: _tournament),
          ],
          const SizedBox(height: 14),
          standings.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, _) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: Text(
                  context.t.tournaments.errors.load,
                  style: AppText.bodyDim,
                ),
              ),
            ),
            data: (page) => page.items.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: Text(
                        isUpcoming ? t.empty : t.emptyLive,
                        style: AppText.bodyDim,
                      ),
                    ),
                  )
                : _Rows(page: page, isUpcoming: isUpcoming),
          ),
        ],
      ),
    );
  }
}

class _Rows extends StatelessWidget {
  const _Rows({required this.page, required this.isUpcoming});

  final TournamentStandingsPage page;
  final bool isUpcoming;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.standings;

    return Column(
      crossAxisAlignment: .stretch,
      children: page.items.indexed.expand((entry) {
        final standing = entry.$2;
        final isDivider =
            page.paidPlaces > 0 && standing.rank == page.paidPlaces;

        return [
          ProfileLink(
            nickname: standing.nickname,
            child: StandingsRow(
              standing: standing,
              isUpcoming: isUpcoming,
              avatar: UserAvatar(avatarUrl: standing.avatarUrl, size: 28),
            ),
          ),
          if (isDivider)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  const Expanded(child: Divider(color: Palette.line)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      t.prizeZone(count: page.paidPlaces),
                      style: AppText.captionFaint,
                    ),
                  ),
                  const Expanded(child: Divider(color: Palette.line)),
                ],
              ),
            ),
        ];
      }).toList(),
    );
  }
}

class _PrizeZoneStrip extends StatelessWidget {
  const _PrizeZoneStrip({required this.prize});

  final TournamentPrizePool prize;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Palette.yellowFill08,
        borderRadius: AppRadii.brSm,
      ),
      child: Wrap(
        spacing: 14,
        runSpacing: 8,
        crossAxisAlignment: .center,
        children: [
          CoinAmount(amount: formatMoney(prize.pool), size: 15),
          Text(
            t.standings.poolNote(count: prize.paidPlaces),
            style: AppText.caption,
          ),
          ...prize.places.map(
            (place) => Row(
              mainAxisSize: .min,
              children: [
                Text(
                  formatPlace(context, place.place),
                  style: AppText.captionFaint,
                ),
                const SizedBox(width: 5),
                Text(formatMoney(place.amount), style: AppText.captionStrong),
              ],
            ),
          ),
          Text(
            prize.isPaidOut
                ? t.prizeModel.paidOut
                : prize.model == .paidEntry
                ? t.prizeModel.escrowEntries
                : t.prizeModel.escrowFund,
            style: AppText.captionFaint,
          ),
        ],
      ),
    );
  }
}
