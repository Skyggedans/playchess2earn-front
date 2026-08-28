import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_live_controller.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/my_rank_strip.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/pool_meter.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/standings_row.dart';
import 'package:playchess2earn/src/features/user/integration/navigation.dart';

/// The field, with the prize ladder folded into it.
///
/// Prizes live inside the standings rather than in a card of their own: what a
/// player wants to know is not "what does this pay" but "what does *my row*
/// pay", and the prize-zone divider answers that in place.
class StandingsBlock extends HookConsumerWidget {
  const StandingsBlock({super.key, required this._tournament});

  final Tournament _tournament;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.standings;
    final page = useState(0);
    final query = useState('');

    final standings = ref.watch(
      tournamentStandingsProvider(
        _tournament.id,
        page.value,
        query: query.value.isEmpty ? null : query.value,
      ),
    );

    // While the arena runs the scoreboard moves every few seconds, so the live
    // topic is the truth and the REST page is only what it started from. The
    // broadcast carries no prize, so the paid-place count and the prize column
    // keep coming from the snapshot.
    // The live frame is the whole field's top rows, so it only belongs on an
    // unfiltered first page — merged into a search result it would put people
    // back who were filtered out.
    final live = _tournament.status.isLive && page.value == 0 && query.value.isEmpty
        ? ref.watch(tournamentLiveControllerProvider(_tournament.id)).value
        : null;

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
            _PrizeZoneStrip(
              prize: _tournament.prize,
              sponsorName: _tournament.sponsorName,
            ),
          ],
          if (_tournament.prize.model == .paidEntry) ...[
            const SizedBox(height: 12),
            PoolMeter(tournament: _tournament),
          ],
          if (_tournament.me != null) ...[
            const SizedBox(height: 14),
            MyRankStrip(tournament: _tournament),
          ],
          const SizedBox(height: 14),
          // The field can be hundreds deep; the path for both of these — `q`,
          // `page`, `size` — has been wired to the API all along with the block
          // pinned to page zero.
          SearchField(
            hintText: t.searchHint,
            value: query.value,
            onSubmitted: (value) {
              query.value = value;
              page.value = 0;
            },
          ),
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
            data: (result) => result.items.isEmpty
                ? EmptyState.line(
                    isUpcoming ? t.empty : t.emptyLive,
                    padding: const EdgeInsets.symmetric(vertical: 32),
                  )
                : Column(
                    crossAxisAlignment: .stretch,
                    children: [
                      _Rows(
                        page: live == null ? result : _merge(result, live),
                        isUpcoming: isUpcoming,
                      ),
                      _StandingsPager(
                        result: result,
                        onPage: (value) => page.value = value,
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// Folds a live frame into the page the REST snapshot supplied.
///
/// Only the moving parts are taken from the broadcast — rank, points, streak,
/// the score chips. The prize column stays as the snapshot left it, because a
/// public topic must not carry what anyone stands to win.
TournamentStandingsPage _merge(
  TournamentStandingsPage page,
  TournamentLiveStandings live,
) {
  final byUser = {for (final row in page.items) row.userId: row};

  return TournamentStandingsPage(
    items: live.standings
        .map(
          (row) => TournamentStanding(
            rank: row.rank,
            userId: row.userId,
            nickname: row.nickname,
            rating: row.rating,
            reputation: byUser[row.userId]?.reputation ?? 0,
            points: row.points,
            gamesPlayed: row.gamesPlayed,
            isOnFire: row.isOnFire,
            lastScores: row.lastScores,
            prize: byUser[row.userId]?.prize ?? 0,
            isMe: byUser[row.userId]?.isMe ?? false,
            avatarUrl: row.avatarUrl,
            place: byUser[row.userId]?.place,
          ),
        )
        .toList(),
    total: live.playerCount,
    page: page.page,
    size: page.size,
    paidPlaces: page.paidPlaces,
    serverNow: live.serverNow,
  );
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
  const _PrizeZoneStrip({required this.prize, required this.sponsorName});

  final TournamentPrizePool prize;

  /// Who paid the boost, when somebody did — the chip names them.
  final String? sponsorName;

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
                // What the place paid before the brand added to it, struck
                // through — otherwise a sponsored event looks like it was
                // always this rich, and the sponsorship does no work.
                if (place.isBoosted) ...[
                  Text(
                    formatMoney(place.base),
                    style: AppText.captionFaint.copyWith(
                      decoration: .lineThrough,
                    ),
                  ),
                  const SizedBox(width: 5),
                ],
                Text(formatMoney(place.amount), style: AppText.captionStrong),
                // Only once it is a fact, not a projection.
                if (place.isPaid) ...[
                  const SizedBox(width: 4),
                  Icon(Icons.check_rounded, size: 13, color: Palette.green),
                  Text(
                    context.t.tournaments.standings.paid,
                    style: AppText.captionStrong.copyWith(color: Palette.green),
                  ),
                ],
              ],
            ),
          ),
          if (prize.sponsorBoost > 0 && sponsorName != null)
            Pill(
              child: Text(
                t.standings.boostedBy(
                  amount: formatMoney(prize.sponsorBoost),
                  brand: sponsorName!.toUpperCase(),
                ),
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

/// Moves through a field too deep to draw at once.
///
/// Silent when everything already fits, which is most tournaments — a pager
/// under a table of twelve is furniture.
class _StandingsPager extends StatelessWidget {
  const _StandingsPager({required this._result, required this._onPage});

  final TournamentStandingsPage _result;
  final ValueChanged<int> _onPage;

  @override
  Widget build(BuildContext context) {
    final pages = (_result.total / _result.size).ceil();

    if (pages <= 1) {
      return const SizedBox.shrink();
    }

    final first = _result.page * _result.size + 1;

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Align(
        alignment: Alignment.centerRight,
        child: PaginationBar(
          current: _result.page,
          total: pages,
          label: context.t.tournaments.paging.range(
            from: '$first',
            to: '${first + _result.items.length - 1}',
            total: '${_result.total}',
          ),
          onFirst: () => _onPage(0),
          onPrevious: () => _onPage(_result.page - 1),
          onNext: () => _onPage(_result.page + 1),
          onLast: () => _onPage(pages - 1),
        ),
      ),
    );
  }
}

