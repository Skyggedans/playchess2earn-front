import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/arena_faq_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/live_translations_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/my_record_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/top_players_block.dart';

/// What sits under the schedule: who is winning, how the format works, the
/// viewer's own record and the boards being played right now.
///
/// One grid of two columns. It was two rows cut differently — 1:1 over 3:2 —
/// and the first row's second half was the record, which draws nothing for a
/// player without a finished tournament: a half-width card beside a hole, over
/// a row whose edges met neither. Reading matter keeps the wide column; the
/// two cards about people and boards share the narrow one.
class LobbyExtrasBlock extends ConsumerWidget {
  const LobbyExtrasBlock({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Asked here as well as inside the card, so the gap under it is only
    // there when the card is.
    final hasRecord =
        ref.watch(tournamentRecordProvider).value?.hasPlayed ?? false;

    return AdaptiveArea(
      at: Breakpoints.desktop,
      narrow: (_) => Column(
        crossAxisAlignment: .stretch,
        children: [
          const TopPlayersBlock(),
          const SizedBox(height: _gap),
          if (hasRecord) ...[
            const MyRecordBlock(),
            const SizedBox(height: _gap),
          ],
          const LiveTranslationsBlock(),
          const SizedBox(height: _gap),
          const ArenaFaqBlock(),
        ],
      ),
      wide: (_) => Row(
        crossAxisAlignment: .start,
        children: [
          const Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: .stretch,
              children: [
                TopPlayersBlock(),
                SizedBox(height: _gap),
                ArenaFaqBlock(),
              ],
            ),
          ),
          const SizedBox(width: _gap),
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: .stretch,
              children: [
                if (hasRecord) ...[
                  const MyRecordBlock(),
                  const SizedBox(height: _gap),
                ],
                const LiveTranslationsBlock(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static const double _gap = 24;
}
