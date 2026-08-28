import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';

/// `t2reach` — what the sponsor's placement on this tournament is reaching.
///
/// Marked "Public" because it is: every figure here is one anybody watching the
/// arena could count for themselves, and none of them names a person. That is
/// also why it sits in the page rather than behind an organizer's login.
class SponsorReachBlock extends ConsumerWidget {
  const SponsorReachBlock({super.key, required this._tournamentId});

  final String _tournamentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.reach;
    final reach = ref.watch(tournamentReachProvider(_tournamentId)).value;

    // Loading and failure both render nothing, deliberately: this panel is a
    // brand's view of numbers that live elsewhere on the page anyway, and an
    // error box in the middle of a tournament would cost the reader more than
    // the missing panel does.
    if (reach == null) return const SizedBox.shrink();

    return SurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              Text(t.title, style: AppText.h3),
              const Spacer(),
              Pill(child: Text(t.public)),
            ],
          ),
          const SizedBox(height: 16),
          _Grid(reach: reach),
          const SizedBox(height: 16),
          const _Footer(),
        ],
      ),
    );
  }
}

/// The width below which the note goes above the button instead of beside it.
/// Not the phone breakpoint: the page's gutter comes from the window, so beside
/// the chat rail a desktop hands this panel about 670px and both halves fit.
const double _stackFooterWidth = 520;

/// The note and the way in.
///
/// Side by side there is room for both; on a phone the sentence was pressed
/// into a column about five characters wide, so it goes above the button
/// instead.
class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.reach;

    return LayoutBuilder(
      builder: (context, constraints) {
        final note = Text(t.note, style: AppText.captionFaint);

        final action = GhostButton(
          onPressed: () => const SponsorsRoute().go(context),
          child: Text(t.action),
        );

        if (constraints.maxWidth <= _stackFooterWidth) {
          return Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            children: [note, const SizedBox(height: 12), action],
          );
        }

        return Row(
          children: [
            Expanded(child: note),
            const SizedBox(width: 12),
            action,
          ],
        );
      },
    );
  }
}

/// The four figures, wrapped rather than in fixed columns — the rail is narrow
/// on a tablet and this panel is not worth a horizontal scroll.
class _Grid extends StatelessWidget {
  const _Grid({required this.reach});

  final TournamentReach reach;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.reach;

    return Wrap(
      spacing: 28,
      runSpacing: 16,
      children: [
        _Cell(value: '${reach.pageViewsToday}', label: t.pageViews),
        _Cell(
          value: '${reach.peakViewers}',
          label: t.peakViewers,
          note: t.watchingNow(count: reach.viewersNow),
        ),
        _Cell(value: '${reach.chatOnline}', label: t.inChat),
        _Cell(
          value: formatMoney(reach.moneyInPlay),
          label: t.moneyInPlay,
          isMoney: true,
        ),
      ],
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.value,
    required this.label,
    this.note,
    this.isMoney = false,
  });

  final String value;
  final String label;
  final String? note;
  final bool isMoney;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        if (isMoney)
          CoinAmount(amount: value, size: 20)
        else
          Text(value, style: AppText.display.copyWith(fontSize: 24)),
        const SizedBox(height: 4),
        Text(label, style: AppText.captionFaint),
        if (note != null) ...[
          const SizedBox(height: 2),
          Text(note!, style: AppText.badge.copyWith(color: Palette.inkDim)),
        ],
      ],
    );
  }
}
