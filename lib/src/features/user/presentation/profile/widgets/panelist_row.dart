import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';

/// One reviewer's public entry in a resolved case's panel (`.pf-panelist`):
/// avatar, nickname, accuracy, their vote and the reasoning behind it.
///
/// Shared by the Tribunal archive, the lockout screen and the appeal decision,
/// which render the same verdict panel — copies that must always agree would be
/// a bug. Takes primitives rather than a `TribunalPanelist` so every caller maps
/// into it.
class PanelistRow extends StatelessWidget {
  const PanelistRow({
    super.key,
    required this.nickname,
    required this.accuracyPct,
    required this.vote,
    required this.rationale,
  });

  final String nickname;
  final int? accuracyPct;

  /// All three ways a reviewer can seal a vote. Not a guilty flag: standing
  /// aside is neither verdict, and a flag would have to call it one of them.
  final VoteChoice vote;
  final String rationale;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.tribunal;
    final pct = accuracyPct;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          TileAvatar(name: nickname, size: 32),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        nickname,
                        overflow: .ellipsis,
                        style: AppText.bodyStrong.copyWith(fontSize: 13),
                      ),
                    ),
                    if (pct != null) ...[
                      const SizedBox(width: 8),
                      Text(
                        t.accuracy(pct: pct),
                        style: AppText.captionFaint.copyWith(fontSize: 11.5),
                      ),
                    ],
                    const SizedBox(width: 8),
                    _VoteChip(vote: vote),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '"$rationale"',
                  style: AppText.caption.copyWith(fontSize: 12.5, height: 1.45),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The reviewer's vote, coloured by which way it went (`.pf-vote`) — and in
/// neither verdict's colour when they abstained.
class _VoteChip extends StatelessWidget {
  const _VoteChip({required this.vote});

  final VoteChoice vote;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.tribunal;

    final (label, color) = switch (vote) {
      .guilty => (t.guilty, Palette.red),
      .notGuilty => (t.notGuilty, Palette.green),
      .abstain => (t.abstained, Palette.inkDim),
    };

    return Text(
      label.toUpperCase(),
      style: AppText.statusLabel.copyWith(fontSize: 10.5, color: color),
    );
  }
}
