import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/features/analysis/application/providers.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/analysis_unlock.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'analysis_unlock.g.dart';

/// The player's unlock of one round's AI analysis, and a credit being spent
/// on it (EG-807).
@immutable
class AnalysisUnlockView {
  const AnalysisUnlockView({
    required this.unlock,
    this.isSpending = false,
    this.refusal,
  });

  final AnalysisUnlock unlock;

  /// A credit is on its way to being spent.
  final bool isSpending;

  /// Why the last spend did not go through; null once one does.
  final AnalysisUnlockRefusal? refusal;
}

/// Where the signed-in player stands on [round] of [gameId]'s AI analysis,
/// and the one action on it: spend a credit — to unlock the round, or for
/// more questions once its own are used.
@riverpod
class AnalysisUnlockController extends _$AnalysisUnlockController {
  @override
  Future<AnalysisUnlockView> build(String gameId, int round) async {
    // A guest has nothing unlocked and nothing to ask the server: the
    // request would only be refused.
    if (await ref.watch(currentUserProvider.future) == null) {
      return const AnalysisUnlockView(
        unlock: AnalysisUnlock(
          isUnlocked: false,
          questionsLeft: 0,
          creditBalance: 0,
          questionsPerCredit: 10,
        ),
      );
    }

    // Listened, not read at the call: the autoDispose use case would be
    // disposed — and the request cancelled — mid-spend.
    ref.listen(unlockAnalysisUseCaseProvider(gameId), (_, _) {});

    final unlock = await ref
        .watch(getAnalysisUnlockUseCaseProvider(gameId))
        .call(gameId: gameId, round: round);

    return AnalysisUnlockView(unlock: unlock);
  }

  /// An answer reported [questionsLeft] on the round (the SSE `done` or
  /// `error`): it is unlocked, with that many left.
  void reportQuestionsLeft(int questionsLeft) => _replace(
    (unlock) => AnalysisUnlock(
      isUnlocked: true,
      questionsLeft: questionsLeft,
      creditBalance: unlock.creditBalance,
      questionsPerCredit: unlock.questionsPerCredit,
    ),
  );

  /// The server refused a question as about a round not unlocked.
  void reportLocked() => _replace(
    (unlock) => AnalysisUnlock(
      isUnlocked: false,
      questionsLeft: 0,
      creditBalance: unlock.creditBalance,
      questionsPerCredit: unlock.questionsPerCredit,
    ),
  );

  void _replace(AnalysisUnlock Function(AnalysisUnlock) change) {
    final current = state.value;

    if (current == null) return;

    state = AsyncData(
      AnalysisUnlockView(
        unlock: change(current.unlock),
        isSpending: current.isSpending,
      ),
    );
  }

  /// Spends a credit on the round; true once it is spent, or once the round
  /// turns out to need none.
  Future<bool> spend() async {
    final current = state.value;

    if (current == null || current.isSpending) return false;

    state = AsyncData(
      AnalysisUnlockView(unlock: current.unlock, isSpending: true),
    );

    try {
      final unlock = await ref
          .read(unlockAnalysisUseCaseProvider(gameId))
          .call(gameId: gameId, round: round);

      if (!ref.mounted) return true;

      state = AsyncData(AnalysisUnlockView(unlock: unlock));

      // The recap is served now and the credits moved; every thread of the
      // round reads its questions from this state.
      ref
        ..invalidate(gameNarrativeFeedProvider)
        ..invalidate(analysisCreditsProvider);

      return true;
    } on Object catch (error) {
      if (ref.mounted) {
        state = AsyncData(
          AnalysisUnlockView(
            unlock: current.unlock,
            refusal: error is AnalysisUnlockException
                ? error.reason
                : AnalysisUnlockRefusal.failed,
          ),
        );
      }

      return false;
    }
  }
}
