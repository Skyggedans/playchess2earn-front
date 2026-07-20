import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

/// One reviewer's public entry in a resolved case's panel (`.pf-panelist`):
/// avatar, nickname, accuracy, their vote and the reasoning behind it.
///
/// Shared by the Tribunal archive and the lockout screen, which render the same
/// verdict panel — two copies that must always agree would be a bug. Takes
/// primitives rather than a `TribunalPanelist` so both callers map into it.
class PanelistRow extends StatelessWidget {
  const PanelistRow({
    super.key,
    required this.nickname,
    required this.accuracyPct,
    required this.isGuilty,
    required this.rationale,
  });

  final String nickname;
  final int? accuracyPct;
  final bool isGuilty;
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
                    _VoteChip(
                      isGuilty: isGuilty,
                      label: isGuilty ? t.guilty : t.notGuilty,
                    ),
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

/// The reviewer's vote, coloured by which way it went (`.pf-vote`).
class _VoteChip extends StatelessWidget {
  const _VoteChip({required this.isGuilty, required this.label});

  final bool isGuilty;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: AppText.statusLabel.copyWith(
        fontSize: 10.5,
        color: isGuilty ? Palette.red : Palette.green,
      ),
    );
  }
}
