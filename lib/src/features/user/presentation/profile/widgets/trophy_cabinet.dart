import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/user/domain/entities/trophy.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/trophy_catalog.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/trophy_state.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/medal.dart';

/// The top four unlocked trophies by XP earned — the mockup's cabinet.
///
/// Its own file because two surfaces draw it: the Trophies tab's hero and the
/// Overview rail's showcase card. Four rather than any other number because
/// the copy that explains it says four
/// (`user.profile.trophies.explainer`).
class TrophyCabinet extends StatelessWidget {
  const TrophyCabinet({super.key, required this.trophies});

  final List<Trophy> trophies;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.trophies;

    final earned =
        trophies
            .where((x) => x.lock == null && trophyStateOf(x).earnedXp > 0)
            .toList()
          ..sort(
            (a, b) =>
                trophyStateOf(b).earnedXp.compareTo(trophyStateOf(a).earnedXp),
          );

    if (earned.isEmpty) {
      return EmptyState.line(t.showcaseEmpty, padding: EdgeInsets.zero);
    }

    return Row(
      mainAxisAlignment: .center,
      mainAxisSize: .min,
      children: earned
          .take(4)
          .map((trophy) => _CabinetSlot(trophy: trophy))
          .toList(),
    );
  }
}

class _CabinetSlot extends StatelessWidget {
  const _CabinetSlot({required this.trophy});

  final Trophy trophy;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.trophies;
    final state = trophyStateOf(trophy);
    final name = t.names[trophy.key.name]!;

    return Tooltip(
      message: name,
      child: SizedBox(
        width: 72,
        child: Column(
          mainAxisSize: .min,
          children: [
            Medal(
              emblem: emblemFor(trophy.key),
              color: rarityColors[trophy.rarity]!,
              tier: state.tier,
              rarity: trophy.rarity,
              isDone: state.isDone,
              size: 44,
            ),
            const SizedBox(height: 6),
            Text(
              name,
              style: AppText.label.copyWith(
                fontSize: 10.5,
                color: Palette.inkDim,
              ),
              textAlign: .center,
              maxLines: 1,
              overflow: .ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
