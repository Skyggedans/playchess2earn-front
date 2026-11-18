import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/create_game/application/providers.dart';
import 'package:playchess2earn/src/features/create_game/presentation/extensions.dart';
import 'package:playchess2earn/src/features/create_game/presentation/sections/sections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/geo/integration/providers.dart';
import 'package:playchess2earn/src/features/recording/integration/providers.dart';
import 'package:playchess2earn/src/features/responsible/integration/providers.dart';
import 'package:playchess2earn/src/features/responsible/integration/widgets.dart';

/// "Create a game" form (Play for Money). A thin orchestrator: it watches
/// [newGameDraftProvider] and hands the current [Game] plus the notifier's
/// `update` to each sub-section, `chooseFairPlay` to the fair-play one.
/// Submission lives in [StartGameSection], which creates the game and navigates
/// to it.
///
/// Collapsing hides the settings, never the action: the summary line and the
/// start button stay, so a viewer who only wants the lobby can fold the form
/// away without losing the ability to post the game they already configured.
class CreateGameForm extends ConsumerWidget {
  const CreateGameForm({
    super.key,
    required this._balance,
    required this._onAddFunds,
    this._onRetryBalance,
    this._onHowItWorks,
  });

  /// Null until the wallet has answered.
  final double? _balance;
  final ValueChanged<double?> _onAddFunds;

  /// Reads the balance again; non-null only when the last read failed.
  final VoidCallback? _onRetryBalance;

  /// Where the fair-play note's "How it works" leads. Null wherever the form is
  /// embedded away from a page that has somewhere to send it — the challenge
  /// dialog, for one — and the note is then plain text.
  final VoidCallback? _onHowItWorks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final game = ref.watch(newGameDraftProvider);
    final draft = ref.read(newGameDraftProvider.notifier);
    final isExpanded = ref.watch(createGameFormExpandedProvider);
    // Read once here and passed down as a plain bool: the sections are dumb by
    // design (the balance already arrives the same way), which keeps them
    // testable without a ProviderScope.
    final isFreePlayOnly = !ref.watch(isRealMoneyAllowedProvider);
    final isScreenCapable = ref.watch(isScreenCaptureSupportedProvider);
    // Same trade the geo flag makes: read once, passed down as plain values, so
    // the sections stay testable without a ProviderScope.
    final responsible = ref.watch(responsibleProvider).value;
    final reachedLossLimit = responsible?.reachedLossLimit;
    final activeBreak = responsible?.activeBreak;

    void reviewLimits() => context.go('/settings/responsible-play');

    return SurfaceCard(
      clip: true,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          _Head(
            isExpanded: isExpanded,
            onToggle: ref.read(createGameFormExpandedProvider.notifier).toggle,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Column(
              crossAxisAlignment: .stretch,
              mainAxisSize: .min,
              spacing: 16,
              children: [
                // A break outranks the loss limit and is checked first: a
                // limit pauses one window, a break closes the money side
                // outright, and drawing "you're down $40 this week" over a
                // self-exclusion names the wrong reason.
                if (activeBreak != null)
                  RgBreakTakeover(
                    kind: activeBreak.kind,
                    endsAt: activeBreak.endsAt,
                    onPlayCasual: () => context.go('/'),
                    onSolvePuzzles: () => context.go('/puzzles'),
                    onReviewBreak: reviewLimits,
                  )
                // A reached loss limit replaces the form rather than
                // disabling it: everything below is about how much to stake,
                // and none of it applies until the window resets.
                else if (reachedLossLimit != null)
                  RgLossTakeover(
                    lostUsd: reachedLossLimit.usedUsd ?? 0,
                    resetsAt: reachedLossLimit.resetsAt,
                    onPlayCasual: () => context.go('/'),
                    onSolvePuzzles: () => context.go('/puzzles'),
                    onReviewLimits: reviewLimits,
                  )
                else ...[
                  if (isExpanded) ...[
                    BalanceAndStakeSection(
                      game: game,
                      onGameUpdated: draft.update,
                      balance: _balance,
                      onAddFunds: _onAddFunds,
                      isFreePlayOnly: isFreePlayOnly,
                      stakeCapUsd: responsible?.stakeCapUsd,
                      stakeCapSetAt: responsible
                          ?.limitFor(.stakePerGame)
                          ?.setAt,
                      isStakeCapPlatform:
                          responsible?.isStakeCapPlatform ?? false,
                      onReviewLimits: reviewLimits,
                    ),
                    ModeAndSideSection(game: game, onGameUpdated: draft.update),
                    TimeControlSection(game: game, onGameUpdated: draft.update),
                    FairPlaySection(
                      game: game,
                      // A tap here is the creator's choice, which the stake
                      // must not move again.
                      onGameUpdated: draft.chooseFairPlay,
                      isScreenCapable: isScreenCapable,
                      onHowItWorks: _onHowItWorks,
                    ),
                    OpponentRatingSection(
                      game: game,
                      onGameUpdated: draft.update,
                    ),
                  ] else
                    _DraftSummary(game: game),
                  StartGameSection(
                    game: game,
                    balance: _balance,
                    onAddFunds: _onAddFunds,
                    onRetryBalance: _onRetryBalance,
                    // The stake cap reached the preset chips and stopped there:
                    // a custom amount, or a preset chosen before the cap was
                    // lowered, walked straight past a live CTA into a refusal.
                    stakeCapUsd: responsible?.stakeCapUsd,
                    isStakeCapPlatform:
                        responsible?.isStakeCapPlatform ?? false,
                    onReviewLimits: reviewLimits,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One line standing in for the folded-away settings.
class _DraftSummary extends StatelessWidget {
  const _DraftSummary({required this.game});

  final Game game;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Row(
        children: [
          Coin(size: 12),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              context.t.home.cg.summary(
                stake: '${game.betAmount}',
                mode: game.variant.label(context),
                tc: game.timeControlLabel,
              ),
              overflow: TextOverflow.ellipsis,
              style: AppText.captionStrong,
            ),
          ),
        ],
      ),
    );
  }
}

class _Head extends StatelessWidget {
  const _Head({required this.isExpanded, required this.onToggle});

  final bool isExpanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onToggle,
      behavior: .opaque,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Palette.line)),
          ),
          child: Row(
            children: [
              // Flexible, so the row divides the room it has: the title was
              // sized to its natural width and overflowed the card by 29px on
              // a 390px phone once the subtitle beside it had already given up
              // everything it had (EG-623).
              //
              // Three shares to the note's two: it is the title that says
              // what the card is, and at an even split a phone read
              // "Create a ga…" beside a note with room to spare (EG-721).
              Flexible(
                flex: 3,
                child: Text(
                  context.t.home.cg.title,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.display.copyWith(fontSize: 19),
                ),
              ),
              const SizedBox(width: 12),
              // The sentence belongs to the form that is on screen
              // (`design/home-form.jsx:83`): "tweak below" is an instruction,
              // and there is nothing below to tweak while it is folded away.
              Expanded(
                flex: 2,
                child: Text(
                  isExpanded
                      ? context.t.home.cg.allOptions
                      : context.t.home.cg.smartDefaults,
                  textAlign: TextAlign.right,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.captionFaint,
                ),
              ),
              const SizedBox(width: 6),
              Tooltip(
                message: isExpanded
                    ? context.t.home.cg.collapse
                    : context.t.home.cg.expand,
                child: Icon(
                  isExpanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: Palette.inkDim,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
