import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_action_button.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

/// The draw offer, over a dimmed board.
///
/// It used to be a line in the footer of the move card — on a desktop, below
/// the fold of the right column, where a player could scroll past the one
/// decision the game was waiting on. Here it covers the board, which is the one
/// place both players are already looking.
///
/// Shows the sender their own offer too. Before this they fell back into the
/// ordinary button row with nothing to say the offer had gone, and pressing ½
/// again only earned a server error.
class DrawOfferOverlay extends ConsumerWidget {
  const DrawOfferOverlay({
    super.key,
    required this.gameId,
    required this.gameState,
    required this.meIsOfferer,
  });

  final String gameId;
  final GameState gameState;
  final bool meIsOfferer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ClipRRect(
      borderRadius: AppRadii.brLg,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 1.5, sigmaY: 1.5),
        child: Container(
          alignment: Alignment.center,
          color: Palette.overlayScrim,
          padding: const EdgeInsets.all(12),
          child: SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                // The mockup's 330 was measured against its 520px board; ours
                // is half as wide again, and at 330 "Accept draw" ellipsises
                // next to "Decline".
                constraints: const BoxConstraints(maxWidth: 380),
                child: Container(
                  decoration: BoxDecoration(
                    color: Palette.navy2,
                    border: Border.all(color: Palette.lineStrong),
                    borderRadius: AppRadii.brXl,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 22,
                  ),
                  child: meIsOfferer
                      ? _SentCard(gameId: gameId, gameState: gameState)
                      : _ReceivedCard(gameId: gameId, gameState: gameState),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReceivedCard extends ConsumerWidget {
  const _ReceivedCard({required this.gameId, required this.gameState});

  final String gameId;
  final GameState gameState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.game.drawOffer;
    final lobby = gameState.lobbyGame;
    final nickname = gameState.offerNickname ?? '';

    final offerer = lobby?.whitePlayer?.nickname == nickname
        ? lobby?.whitePlayer
        : lobby?.blackPlayer;

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        Center(
          child: TileAvatar(
            name: nickname,
            imageUrl: offerer?.avatarUrl,
            size: 44,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          l10n.title(nickname: nickname),
          textAlign: .center,
          style: AppText.display.copyWith(fontSize: 21),
        ),
        _StakeNote(gameState: gameState),
        const SizedBox(height: 16),
        Row(
          spacing: 10,
          children: [
            GameActionButton(
              label: l10n.decline,
              icon: Icons.close,
              isPrimary: false,
              onPressed: () => ref
                  .read(gameControllerProvider(gameId).notifier)
                  .declineDraw(),
            ),
            GameActionButton(
              label: l10n.accept,
              icon: Icons.handshake_outlined,
              isPrimary: true,
              onPressed: () => ref
                  .read(gameControllerProvider(gameId).notifier)
                  .acceptDraw(),
            ),
          ],
        ),
      ],
    );
  }
}

class _SentCard extends ConsumerWidget {
  const _SentCard({required this.gameId, required this.gameState});

  final String gameId;
  final GameState gameState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.game.drawOffer;
    final lobby = gameState.lobbyGame;

    final opponent = gameState.ownSide == .white
        ? lobby?.blackPlayer
        : lobby?.whitePlayer;

    final nickname =
        (gameState.ownSide == .white
            ? gameState.blackPlayerNickname
            : gameState.whitePlayerNickname) ??
        '';

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        Center(
          child: TileAvatar(
            name: nickname,
            imageUrl: opponent?.avatarUrl,
            size: 44,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          l10n.sentTitle,
          textAlign: .center,
          style: AppText.display.copyWith(fontSize: 21),
        ),
        const SizedBox(height: 6),
        Text(
          l10n.sentSubtitle(nickname: nickname),
          textAlign: .center,
          style: AppText.caption.copyWith(color: Palette.inkDim, height: 1.45),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            GameActionButton(
              label: l10n.withdraw,
              icon: Icons.undo,
              isPrimary: false,
              // The same CANCEL the decline sends: the server lets either side
              // take the offer off the table.
              onPressed: () => ref
                  .read(gameControllerProvider(gameId).notifier)
                  .declineDraw(),
            ),
          ],
        ),
      ],
    );
  }
}

/// What accepting is worth.
///
/// A draw refunds both stakes in full — the rake is only taken off a decisive
/// result — so this says the stake comes back rather than the mockup's "split
/// the pot", which would quote the player a smaller number than they get. It
/// says nothing about the rating either: Glicko-2 moves on a draw.
class _StakeNote extends StatelessWidget {
  const _StakeNote({required this.gameState});

  final GameState gameState;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.game.drawOffer;
    final stake = gameState.lobbyGame?.bet;

    if (stake == null || stake.isZero) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: l10n.stakeBackLead),
            WidgetSpan(
              alignment: .middle,
              child: CoinAmount(
                amount: formatMoneyNoTrailingZeroes(stake),
                size: 13,
              ),
            ),
            TextSpan(text: l10n.stakeBackTail),
          ],
        ),
        textAlign: .center,
        style: AppText.caption.copyWith(color: Palette.inkDim, height: 1.45),
      ),
    );
  }
}
