import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/features/promotions/application/promotions_providers.dart';
import 'package:playchess2earn/src/features/promotions/domain/entities/promotion.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'pawn_promotion_controller.g.dart';

/// Where the Pawn Promotion board stands (EG-815).
@immutable
class PawnPromotionState {
  const PawnPromotionState({
    this.attempt,
    this.lastStep,
    this.isBusy = false,
    this.refusal,
  });

  /// The pawn on the board; null before one is placed.
  final PromotionAttempt? attempt;

  /// What the last step drew — the outcome the board animates.
  final PromotionStepResult? lastStep;

  /// A start or a step is on its way to the server.
  final bool isBusy;

  /// Why the last start or step was refused; null once one goes through.
  final PromotionRefusal? refusal;

  /// The rank the pawn stands on, 2 before it is placed.
  int get rank => attempt?.rank ?? 2;

  bool get isPlaying => attempt?.status == .inProgress;

  bool get isFinished => attempt?.status.isFinished ?? false;

  /// Everything the attempt has paid so far: gifts, then the piece.
  List<PromotionPrize> get collected => attempt?.prizes ?? const [];
}

/// Plays one campaign's Pawn Promotion: places a pawn, then advances it a
/// rank at a time. The server rolls every outcome; this only asks.
///
/// A start and a step each keep their client key until the server has
/// answered them one way or the other, so a retry after a lost answer sends
/// the same key and gets back what the first request drew — the server rolls
/// nothing twice. A refusal is final, and the next try is a new request.
@riverpod
class PawnPromotionController extends _$PawnPromotionController {
  String? _attemptKey;
  String? _stepKey;

  @override
  PawnPromotionState build(int campaignId) {
    // Listened, not read at the call: an autoDispose use case with no one
    // listening would be disposed mid-request.
    ref
      ..listen(startPromotionAttemptUseCaseProvider, (_, _) {})
      ..listen(takePromotionStepUseCaseProvider, (_, _) {});

    return const PawnPromotionState();
  }

  /// Places a pawn — or picks up the one still on the board, which the server
  /// hands back for any start while it is in progress.
  Future<void> start() async {
    if (state.isBusy) return;

    final key = _attemptKey ??= ref.read(promotionClientKeysProvider)();

    state = PawnPromotionState(isBusy: true, attempt: state.attempt);

    try {
      final attempt = await ref
          .read(startPromotionAttemptUseCaseProvider)
          .call(campaignId, clientAttemptId: key);

      _attemptKey = null;

      if (!ref.mounted) return;

      state = PawnPromotionState(attempt: attempt);
      _refreshProgress();
    } on PromotionException catch (error) {
      if (error.refusal != .failed) _attemptKey = null;

      if (ref.mounted) {
        state = PawnPromotionState(
          attempt: state.attempt,
          refusal: error.refusal,
        );
      }
    }
  }

  /// Advances the pawn one rank.
  Future<void> advance() async {
    final attempt = state.attempt;

    if (state.isBusy || attempt == null || !state.isPlaying) return;

    final key = _stepKey ??= ref.read(promotionClientKeysProvider)();

    state = PawnPromotionState(
      attempt: attempt,
      lastStep: state.lastStep,
      isBusy: true,
    );

    try {
      final result = await ref
          .read(takePromotionStepUseCaseProvider)
          .call(campaignId, attempt.id, clientStepId: key);

      _stepKey = null;

      if (!ref.mounted) return;

      state = PawnPromotionState(attempt: result.attempt, lastStep: result);

      if (result.attempt.status.isFinished) _refreshProgress();
    } on PromotionException catch (error) {
      if (error.refusal != .failed) _stepKey = null;

      if (ref.mounted) {
        state = PawnPromotionState(
          attempt: attempt,
          lastStep: state.lastStep,
          refusal: error.refusal,
        );
      }
    }
  }

  /// Clears a finished attempt off the board for the next pawn.
  void clear() {
    _attemptKey = null;
    _stepKey = null;
    state = const PawnPromotionState();
  }

  void _refreshProgress() {
    ref
      ..invalidate(promotionDetailProvider(campaignId))
      ..invalidate(livePromotionsProvider);
  }
}
