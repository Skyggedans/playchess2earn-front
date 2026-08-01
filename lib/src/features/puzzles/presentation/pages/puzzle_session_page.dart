import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/application/puzzle_session_controller.dart';
import 'package:playchess2earn/src/features/puzzles/application/puzzles_provider.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_board.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_result_card.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_solve_foot.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_solve_head.dart';

/// The solving screen for one session.
class PuzzleSessionPage extends ConsumerWidget {
  const PuzzleSessionPage({super.key, required this._sessionId});

  final String _sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(puzzleSessionControllerProvider(_sessionId));

    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppLayout.contentSidePadding,
                24,
                AppLayout.contentSidePadding,
                AppLayout.contentBottomPadding,
              ),
              child: state.when(
                loading: () => const _SolveLoading(),
                error: (_, _) => const _SolveError(),
                data: (data) => _SolveBody(state: data, sessionId: _sessionId),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SolveBody extends ConsumerWidget {
  const _SolveBody({required this.state, required this.sessionId});

  final PuzzleSolveState state;
  final String sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(
      puzzleSessionControllerProvider(sessionId).notifier,
    );

    final session = state.session;
    final serve = state.current;

    void backToLobby() {
      // Re-read the hub so the streak and stats reflect what just happened.
      ref.invalidate(puzzleHubProvider);
      const PuzzlesRoute().go(context);
    }

    Future<void> playAgain() async {
      try {
        final next = await ref.read(startFreePuzzleUseCaseProvider).call();

        if (context.mounted) {
          ref.invalidate(puzzleHubProvider);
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

    if (session.status.isOver || serve == null) {
      return PuzzleResultCard(
        session: session,
        onBackToLobby: backToLobby,
        onPlayAgain: playAgain,
      );
    }

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        PuzzleSolveHead(
          session: session,
          onLeave: () async {
            await controller.leave();

            if (context.mounted) backToLobby();
          },
        ),
        const SizedBox(height: 16),
        // A wrong move shakes the board, which is the feedback the mockup gives
        // — but it happens only once the server has said so.
        ShakeableDialog(
          child: AspectRatio(
            aspectRatio: 1,
            child: PuzzleBoard(
              fen: serve.fen,
              hintSquare: state.hintSquare,
              isLocked: state.isSubmitting,
              onMove: controller.submitMove,
            ),
          ),
        ),
        const SizedBox(height: 16),
        PuzzleSolveFoot(
          serve: serve,
          isWrong: state.isWrong,
          isSolved: state.isSolved,
          hintSquare: state.hintSquare,
          canHint: state.hintSquare == null && !state.isSubmitting,
          onHint: controller.requestHint,
        ),
      ],
    );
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
