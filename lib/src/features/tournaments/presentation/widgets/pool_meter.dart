import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';

/// How the paid-entry pool is filling up.
///
/// Only meaningful while entries are still open on a pooled event: a guaranteed
/// fund does not grow, and a settled pool is a fact rather than a forecast. The
/// projected total is what a full field would build, which is the number the
/// wizard promised the organizer.
class PoolMeter extends StatelessWidget {
  const PoolMeter({super.key, required this._tournament});

  final Tournament _tournament;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.pool;
    final prize = _tournament.prize;

    if (prize.model != .paidEntry || prize.isPaidOut) {
      return const SizedBox.shrink();
    }

    final cap = _tournament.maxPlayers;
    final taken = _tournament.playerCount;
    final progress = cap <= 0 ? 0.0 : (taken / cap).clamp(0.0, 1.0);

    // What a full field would build, after the same house cut the server takes.
    final full = prize.entryFee * cap * (10000 - prize.rakeBps) / 10000;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brSm,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            children: [
              Text(t.growsWithEntries, style: AppText.captionFaint),
              const Spacer(),
              CoinAmount(amount: formatMoney(prize.pool), size: 15),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: AppRadii.brSm,
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: Palette.navy2,
              valueColor: const AlwaysStoppedAnimation(Palette.yellow),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                t.entries(
                  taken: taken,
                  cap: cap,
                  fee: formatMoney(prize.entryFee),
                ),
                style: AppText.captionFaint,
              ),
              const Spacer(),
              Text(
                t.full(amount: formatMoney(full)),
                style: AppText.captionFaint,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
