import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/features/fair_play/integration/fair_play_consent_adapter.dart';
import 'package:playchess2earn/src/features/puzzles/application/puzzle_session_controller.dart';
import 'package:playchess2earn/src/features/puzzles/application/puzzles_provider.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/dialogs/finish_early_dialog.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_mode_look.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_board.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_countdown_veil.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_matching_card.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_move_feedback.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_result_card.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_solve_foot.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_solve_head.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/rails/duel_rail.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/rails/race_rail.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/rails/rush_rail.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/rails/standings_rail.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

/// The page's top padding, which the fitted board column leaves room for.
const double _pageTop = 24;

/// The least height the head, the board and the hint bar are given together.
///
/// Room for a board of about 280 — still playable — under a head and over a
/// hint bar; a window shorter than this scrolls, as every window used to.
const double _minBoardColumnHeight = 520;

/// The solving screen for one session.
class PuzzleSessionPage extends ConsumerWidget {
  const PuzzleSessionPage({super.key, required this._sessionId});

  final String _sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(puzzleSessionControllerProvider(_sessionId));

    return ColoredBox(
      color: Palette.navy1,
      // The height the page scrolls in is what the board is fitted to.
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: PageContent(
            top: _pageTop,
            child: state.when(
              loading: () => const _SolveLoading(),
              error: (_, _) => const _SolveError(),
              data: (data) => _SolveBody(
                state: data,
                sessionId: _sessionId,
                viewportHeight: constraints.maxHeight,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SolveBody extends ConsumerWidget {
  const _SolveBody({
    required this.state,
    required this.sessionId,
    required this.viewportHeight,
  });

  final PuzzleSolveState state;
  final String sessionId;

  /// The height the page scrolls in.
  final double viewportHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Read at call time, never captured at build: the controller is
    // autoDispose, and an instance captured here can be dead by the tap.
    PuzzleSessionController controller() =>
        ref.read(puzzleSessionControllerProvider(sessionId).notifier);

    void report(String message) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }

    // A request that failed leaves the board where it was; the player is told
    // and can simply try again.
    Future<void> submitMove(String uci, PuzzleInputKind inputKind) async {
      try {
        await controller().submitMove(uci, inputKind: inputKind);
      } catch (_) {
        if (context.mounted) report(context.t.puzzles.errors.moveFailed);
      }
    }

    Future<void> requestHint() async {
      try {
        await controller().requestHint();
      } catch (_) {
        if (context.mounted) report(context.t.puzzles.errors.hintFailed);
      }
    }

    final session = state.session;
    final serve = state.current;

    void backToLobby() {
      // Re-read the hub so the streak and stats reflect what just happened.
      ref.invalidate(puzzleHubProvider);
      const PuzzlesRoute().go(context);
    }

    /// Restarts the same mode at the same stake.
    ///
    /// A staked replay re-checks the balance first: the session that just ended
    /// may well have consumed it, and the honest answer is the add-funds route
    /// rather than a rejected request. A balance that has not arrived is not
    /// a zero, though: then the server, which refuses a stake it cannot cover,
    /// is the one to judge (EG-767).
    Future<void> playAgain() async {
      final balance = ref.read(walletBalanceProvider).value?.availableUsd;

      if (session.mode.isPaid && balance != null && balance < session.stake) {
        ref.invalidate(puzzleHubProvider);
        const WalletDepositRoute().push<void>(context);

        return;
      }

      // A paid replay is a paid entry like any other (EG-825).
      if (session.mode.isPaid && !await ensurePaidPlayConsent(context, ref)) {
        return;
      }

      if (!context.mounted) return;

      try {
        final next = session.mode.isPaid
            ? await ref
                  .read(startPuzzleSessionUseCaseProvider)
                  .call(mode: session.mode, stake: session.stake)
            : await ref.read(startFreePuzzleUseCaseProvider).call();

        if (context.mounted) {
          ref.invalidate(puzzleHubProvider);
          ref.invalidate(walletBalanceProvider);
          PuzzleSessionRoute(next.id).go(context);
        }
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.t.puzzles.errors.noPuzzles)),
          );
        }
      }
    }

    if (session.status.isOver ||
        session.status == PuzzleSessionStatus.canceled) {
      return PuzzleResultCard(session: session, onPlayAgain: playAgain);
    }

    // Waiting for a field. The stake is already escrowed against this session,
    // so leaving is a real cancel that refunds — not just closing a dialog.
    if (session.status == PuzzleSessionStatus.matching) {
      return PuzzleMatchingCard(
        session: session,
        onLeave: () async {
          await controller().leave();

          if (context.mounted) backToLobby();
        },
      );
    }

    // A tournament player who finished early (EG-778) keeps a frozen board
    // and the standings until the field settles, rather than a result card
    // for a session that has not paid anybody yet.
    final isFinished = session.you?.isFinished ?? false;

    /// Asks first, then freezes the run; the session plays on for the field.
    Future<void> finishEarly() async {
      final isConfirmed = await showFinishEarlyDialog(
        context,
        score: session.you?.score ?? 0,
      );

      if (!isConfirmed || !context.mounted) return;

      try {
        await controller().finishEarly();
      } catch (_) {
        if (context.mounted) {
          report(context.t.puzzles.rails.tournament.finishFailed);
        }
      }
    }

    if (serve == null && isFinished && session.mode == .tournament) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: StandingsRail(session: session),
        ),
      );
    }

    if (serve == null) {
      return PuzzleResultCard(session: session, onPlayAgain: playAgain);
    }

    Future<void> cashOut() async {
      try {
        await ref.read(cashOutPuzzleSessionUseCaseProvider).call(session.id);

        if (context.mounted) {
          // The payout has landed, so the app bar's balance pill is stale.
          ref.invalidate(walletBalanceProvider);
          ref.invalidate(puzzleSessionControllerProvider(sessionId));
        }
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.t.puzzles.rails.rush.cashOutFailed)),
          );
        }
      }
    }

    // The head, the board and the hint bar share the window: the board takes
    // what the other two leave, so the whole problem is in view at once, as on
    // the game page. On a phone the width binds first and nothing changes.
    final columnHeight = math.max(
      viewportHeight - _pageTop - AppSpacing.gap,
      _minBoardColumnHeight,
    );

    final board = ConstrainedBox(
      constraints: BoxConstraints(maxHeight: columnHeight),
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          PuzzleSolveHead(
            session: session,
            onLeave: () async {
              // Leaving a running tournament is the viewer's own finish
              // (EG-781): the field plays on, so the viewer stays to wait for
              // the standings rather than ending the session for everybody.
              if (session.isFinishable) return finishEarly();

              await controller().leave();

              if (context.mounted) backToLobby();
            },
          ),
          const SizedBox(height: 16),
          // A wrong move shakes the board, which is the feedback the mockup gives
          // — but it happens only once the server has said so.
          //
          // Loose inside the room left, so the square is the largest that fits
          // both the width and that height, and sits at the top of it.
          Flexible(
            child: Align(
              alignment: .topCenter,
              heightFactor: 1,
              child: ShakeableDialog(
                child: _ShakeOnWrongMove(
                  sessionId: sessionId,
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: PuzzleBoard(
                            fen: serve.fen,
                            hintSquare: state.hintSquare,
                            // Locked through the countdown too: the server refuses
                            // an early move, so offering one would only invite a 425.
                            // A finished player's board is frozen where they left
                            // it; the server refuses their moves as well.
                            isLocked:
                                state.isSubmitting ||
                                session.isCountingDown ||
                                isFinished,
                            onMove: submitMove,
                            onPointerActivity: () =>
                                controller().recordPointer(),
                            onHover: () => controller().recordHover(),
                          ),
                        ),
                        if (state.lastResult case final result?)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: PuzzleMoveFeedback(
                                key: ObjectKey(result),
                                result: result,
                                accent: session.mode.accent,
                              ),
                            ),
                          ),
                        if (session.isCountingDown)
                          Positioned.fill(
                            child: PuzzleCountdownVeil(session: session),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          PuzzleSolveFoot(
            serve: serve,
            isWrong: state.isWrong,
            isSolved: state.isSolved,
            hintSquare: state.hintSquare,
            canHint:
                state.hintSquare == null && !state.isSubmitting && !isFinished,
            onHint: requestHint,
          ),
        ],
      ),
    );

    final rail = switch (session.mode) {
      PuzzleMode.rush => RushRail(
        session: session,
        isBusy: state.isSubmitting,
        onCashOut: cashOut,
      ),
      PuzzleMode.duel => DuelRail(session: session),
      PuzzleMode.race => RaceRail(session: session),
      PuzzleMode.tournament => StandingsRail(
        session: session,
        isBusy: state.isSubmitting,
        onFinishEarly: finishEarly,
      ),
      _ => null,
    };

    if (rail == null) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: board,
        ),
      );
    }

    return AdaptiveArea(
      at: Breakpoints.laptop,
      narrow: (_) => Column(
        crossAxisAlignment: .stretch,
        children: [board, const SizedBox(height: 20), rail],
      ),
      wide: (_) => Row(
        crossAxisAlignment: .start,
        children: [
          Expanded(child: board),
          const SizedBox(width: 22),
          SizedBox(width: 320, child: rail),
        ],
      ),
    );
  }
}

/// Shakes the board when the server calls a move wrong.
///
/// Sits under the [ShakeableDialog] so its notification has somewhere to
/// bubble to, and compares verdicts by identity: two misses in a row can carry
/// equal numbers, and each one is its own shake.
class _ShakeOnWrongMove extends ConsumerWidget {
  const _ShakeOnWrongMove({required this.sessionId, required this.child});

  final String sessionId;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(puzzleSessionControllerProvider(sessionId), (previous, next) {
      final result = next.value?.lastResult;
      final isNewVerdict = !identical(previous?.value?.lastResult, result);

      if (isNewVerdict && result != null && !result.isCorrect) {
        ShakeNotification().dispatch(context);
      }
    });

    return child;
  }
}

class _SolveLoading extends StatelessWidget {
  const _SolveLoading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 120),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class _SolveError extends StatelessWidget {
  const _SolveError();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 120),
      child: Center(
        child: Text(
          context.t.puzzles.errors.sessionGone,
          style: AppText.bodyDim,
        ),
      ),
    );
  }
}
