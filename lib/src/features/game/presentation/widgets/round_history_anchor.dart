import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/entities.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_side.dart';

/// Wraps the info-bar score chip with the head-to-head round-history dropdown.
/// Only interactive once the game is finished (the analysis is showing); picking
/// a round re-points the whole analysis (board + panels) to that round.
class RoundHistoryAnchor extends ConsumerWidget {
  const RoundHistoryAnchor({
    super.key,
    required this.gameId,
    required this.gameState,
    required this.enabled,
    required this.child,
  });

  final String gameId;
  final GameState gameState;
  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!enabled) {
      return child;
    }

    final rounds = ref.watch(gameRoundsProvider(gameId)).value ?? const [];

    // Nothing to choose between with a single round — show the score plainly.
    if (rounds.length < 2) {
      return child;
    }

    return MenuAnchor(
      style: MenuStyle(
        backgroundColor: const WidgetStatePropertyAll(Palette.navy2),
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: AppRadii.brMd,
            side: const BorderSide(color: Palette.lineStrong),
          ),
        ),
      ),
      builder: (context, controller, _) => InkWell(
        borderRadius: AppRadii.brSm,
        onTap: () => controller.isOpen ? controller.close() : controller.open(),
        child: Row(
          mainAxisSize: .min,
          spacing: 3,
          children: [
            child,
            const Icon(
              Icons.keyboard_arrow_down,
              size: 16,
              color: Palette.inkDim,
            ),
          ],
        ),
      ),
      menuChildren: [
        _RoundHistoryPanel(
          gameId: gameId,
          gameState: gameState,
          rounds: rounds,
        ),
      ],
    );
  }
}

class _RoundHistoryPanel extends ConsumerWidget {
  const _RoundHistoryPanel({
    required this.gameId,
    required this.gameState,
    required this.rounds,
  });

  final String gameId;
  final GameState gameState;
  final List<GameRound> rounds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cursor = ref.watch(analysisCursorProvider(gameId));
    final selectedRound = cursor.round ?? gameState.currentRoundNumber;
    final whiteRating = gameState.lobbyGame?.whitePlayer?.rating;
    final blackRating = gameState.lobbyGame?.blackPlayer?.rating;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 360, minWidth: 300),
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          // Header — players + cumulative match score.
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Palette.line)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    gameState.whitePlayerNickname ?? '—',
                    overflow: .ellipsis,
                    style: AppText.captionStrong,
                  ),
                ),
                Text(
                  '${gameState.whitePlayerScore} – ${gameState.blackPlayerScore}',
                  style: AppText.bodyStrong.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Expanded(
                  child: Text(
                    gameState.blackPlayerNickname ?? '—',
                    overflow: .ellipsis,
                    textAlign: .end,
                    style: AppText.captionStrong,
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: .min,
                children: rounds
                    .map(
                      (round) => _RoundRow(
                        round: round,
                        whiteRating: whiteRating,
                        blackRating: blackRating,
                        isSelected: round.number == selectedRound,
                        onTap: () {
                          ref
                              .read(analysisCursorProvider(gameId).notifier)
                              .selectRound(round.number);
                          MenuController.maybeOf(context)?.close();
                        },
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundRow extends StatelessWidget {
  const _RoundRow({
    required this.round,
    required this.whiteRating,
    required this.blackRating,
    required this.isSelected,
    required this.onTap,
  });

  final GameRound round;
  final int? whiteRating;
  final int? blackRating;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final whiteResult = switch (round.winnerSide) {
      GameSide.white => '1',
      GameSide.black => '0',
      null => '½',
    };

    final blackResult = switch (round.winnerSide) {
      GameSide.white => '0',
      GameSide.black => '1',
      null => '½',
    };

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        color: isSelected ? Palette.yellowFill12 : Colors.transparent,
        child: Row(
          children: [
            Expanded(child: _Rating(rating: whiteRating, alignEnd: false)),
            _ResultCell(result: whiteResult, side: GameSide.white),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Icon(Icons.circle, size: 5, color: Palette.inkFaint),
            ),
            _ResultCell(result: blackResult, side: GameSide.black),
            Expanded(child: _Rating(rating: blackRating, alignEnd: true)),
          ],
        ),
      ),
    );
  }
}

class _Rating extends StatelessWidget {
  const _Rating({required this.rating, required this.alignEnd});

  final int? rating;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    // Per-round rating deltas aren't tracked yet, so the delta reads ±0.
    return Row(
      mainAxisAlignment: alignEnd ? .end : .start,
      spacing: 5,
      children: [
        if (alignEnd) const _Delta(),
        Text(
          '${rating ?? '—'}',
          style: AppText.caption.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        if (!alignEnd) const _Delta(),
      ],
    );
  }
}

class _Delta extends StatelessWidget {
  const _Delta();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: Palette.navyPanel,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        '±0',
        style: AppText.label.copyWith(fontSize: 9.5, color: Palette.inkDim),
      ),
    );
  }
}

class _ResultCell extends StatelessWidget {
  const _ResultCell({required this.result, required this.side});

  final String result;
  final GameSide side;

  @override
  Widget build(BuildContext context) {
    final color = switch (result) {
      '1' => Palette.green,
      '0' => Palette.red,
      _ => Palette.inkDim,
    };

    return SizedBox(
      width: 16,
      child: Text(
        result,
        textAlign: .center,
        style: AppText.bodyStrong.copyWith(color: color),
      ),
    );
  }
}
