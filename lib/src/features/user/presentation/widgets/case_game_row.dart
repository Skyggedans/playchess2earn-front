import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/recent_game_mapper.dart';

/// The one round a Tribunal case is about, as a row a reader can open.
///
/// Shared because the server's own DTO says it is "for the archive and the
/// lockout screen" (TribunalCaseGameDto) — it lived private to the lockout
/// page, so the public archive, which is the record anyone may audit, printed
/// a consensus with no way to open the game it was about (EG-671).
///
/// The labels stay in the `lockout.happened` block rather than being copied
/// into a tribunal one: four strings in two places is four strings that drift.
class CaseGameRow extends StatelessWidget {
  const CaseGameRow({required this.game, this.replayKey, super.key});

  final TribunalCaseGame game;

  /// The handle the E2E presses. Each host passes its own, because one key in
  /// two places on one screen is not a handle.
  final Key? replayKey;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.lockout.happened;

    return Wrap(
      crossAxisAlignment: .center,
      spacing: 12,
      runSpacing: 6,
      children: [
        Text(
          t.flaggedGame(id: game.gameId),
          style: AppText.captionStrong.copyWith(color: Palette.inkDim),
        ),
        Text(
          t.versus(
            opponent: game.opponentNickname,
            timeControl: timeControlLabel(game.timeBase, game.timeIncrement),
          ),
          style: AppText.caption.copyWith(fontSize: 13),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
          decoration: BoxDecoration(
            color: Palette.navy2,
            borderRadius: const BorderRadius.all(Radius.circular(999)),
            border: Border.all(color: Palette.line),
          ),
          child: Text(
            t.stake(amount: game.stake.toStringAsFixed(2)),
            style: AppText.captionStrong.copyWith(fontSize: 11.5),
          ),
        ),
        PfCardLink(
          key: replayKey,
          label: t.replay,
          onTap: () =>
              GameRoute(game.gameId, round: game.roundNumber).go(context),
        ),
      ],
    );
  }
}
