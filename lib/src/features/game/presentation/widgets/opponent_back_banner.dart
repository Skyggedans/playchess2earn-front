import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';

/// Says out loud that the opponent came back.
///
/// The offline banner above it simply disappears the moment the server reports
/// them online again, which leaves the player who was watching a countdown to a
/// forfeit with no idea what happened to it. The twin of
/// [ConnectionRestoredBanner], for the other side of the table.
class OpponentBackBanner extends ConsumerWidget {
  const OpponentBackBanner({super.key, required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.game.connection.restored;
    final gameState = ref.watch(gameStateFeedProvider(_gameId)).value;

    if (!ref.watch(opponentBackNoticeProvider(_gameId)) || gameState == null) {
      return const SizedBox.shrink();
    }

    final opponent =
        (gameState.ownSide == .white
            ? gameState.blackPlayerNickname
            : gameState.whitePlayerNickname) ??
        '';

    return Padding(
      // Its own spacing, like its twin: the banner is absent most of the time,
      // and a gap from the parent would leave a hole above the board.
      padding: const EdgeInsets.only(top: AppSpacing.gap),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Palette.greenFill16,
          borderRadius: AppRadii.brLg,
          border: Border.all(color: Palette.green.withValues(alpha: 0.35)),
        ),
        child: Row(
          crossAxisAlignment: .center,
          spacing: 14,
          children: [
            const GlyphBadge(
              icon: Icons.check,
              background: Palette.greenFill16,
              foreground: Palette.green,
            ),
            Expanded(
              child: Text(
                l10n.opponentBack(opponent: opponent),
                style: AppText.bodyBold,
              ),
            ),
            GhostButton(
              onPressed: () => ref
                  .read(opponentBackNoticeProvider(_gameId).notifier)
                  .dismiss(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              child: Text(l10n.gotIt, style: AppText.captionStrong),
            ),
          ],
        ),
      ),
    );
  }
}
