import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/lobby_brand_band.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/speed_glyph.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/sponsor_tag.dart';

/// The seventh frame of the launch storyboard — the event as the lobby shows
/// it: the brand's band over its row, and how many have joined against the
/// pool. Drawn where the organizer lands after creating, so the page they are
/// on already looks like the page their players will see.
///
/// Reads the same `tournamentProvider` the arena page does, so the joined
/// count moves as players register and the pool grows with them.
class TournamentLiveRowBlock extends ConsumerWidget {
  const TournamentLiveRowBlock({super.key, required this._tournamentId});

  final String _tournamentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tournament = ref.watch(tournamentProvider(_tournamentId));

    return switch (tournament) {
      AsyncData(value: final loaded) => _LiveRow(tournament: loaded),
      // The page's own button still opens the event; a row that could not
      // load says nothing rather than something wrong.
      AsyncError() => const SizedBox.shrink(),
      _ => const PfCardSpinner(),
    };
  }
}

class _LiveRow extends StatelessWidget {
  const _LiveRow({required this.tournament});

  final Tournament tournament;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.liveRow;
    final sponsorName = tournament.sponsorName;
    final accent = sponsorName == null
        ? null
        : sponsorAccent(tournament.sponsorAccent);

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        if (sponsorName != null) ...[
          LobbyBrandBand(
            name: sponsorName,
            accent: tournament.sponsorAccent,
            slug: tournament.sponsorSlug,
            caption: tournament.name,
          ),
          const SizedBox(height: 6),
        ],
        InkWell(
          borderRadius: AppRadii.brMd,
          onTap: () => TournamentRoute(tournament.id).go(context),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: accent?.withValues(alpha: 0.07),
              borderRadius: AppRadii.brMd,
              border: Border(
                left: BorderSide(color: speedTone(tournament.speed), width: 3),
              ),
            ),
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Row(
                  children: [
                    SpeedGlyph(speed: tournament.speed, size: 16),
                    const SizedBox(width: 8),
                    if (accent != null) ...[
                      BrandDot(accent: accent),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Text(
                        tournament.name,
                        style: AppText.bodyBold,
                        maxLines: 1,
                        overflow: .ellipsis,
                      ),
                    ),
                    if (accent != null) ...[
                      const SizedBox(width: 8),
                      SponsorTag(accent: accent, slug: tournament.sponsorSlug),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      t.joinedPool(count: tournament.playerCount),
                      style: AppText.captionStrong.copyWith(
                        color: Palette.green,
                      ),
                    ),
                    const SizedBox(width: 6),
                    CoinAmount(
                      amount: formatMoney(tournament.prize.pool),
                      size: 12,
                      color: Palette.green,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
