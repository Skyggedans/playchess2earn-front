import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/data/api/analysis_credits_api.dart';
import 'package:playchess2earn/src/features/wallet/data/repositories/analysis_credits_repository_impl.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/analysis_credits.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/analysis_credits_repository.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/buy_analysis_credit_pack_use_case.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/get_analysis_credits_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'analysis_credits_provider.g.dart';

/// The credits are the player's own, so every call carries the JWT.
@riverpod
AnalysisCreditsRepository analysisCreditsRepository(Ref ref) =>
    AnalysisCreditsRepositoryImpl(
      api: AnalysisCreditsApi(
        ref.watch(authorizedDioProvider),
        baseUrl: AppConfig.baseurl,
      ),
    );

@riverpod
GetAnalysisCreditsUseCase getAnalysisCreditsUseCase(Ref ref) =>
    GetAnalysisCreditsUseCase(
      repository: ref.watch(analysisCreditsRepositoryProvider),
    );

@riverpod
BuyAnalysisCreditPackUseCase buyAnalysisCreditPackUseCase(Ref ref) =>
    BuyAnalysisCreditPackUseCase(
      repository: ref.watch(analysisCreditsRepositoryProvider),
    );

/// The signed-in player's AI analysis credits and the packs on sale (EG-807).
@riverpod
Future<AnalysisCredits> analysisCredits(Ref ref) =>
    ref.watch(getAnalysisCreditsUseCaseProvider).call();

/// Where buying a pack stands.
@immutable
class AnalysisCreditPurchaseState {
  const AnalysisCreditPurchaseState({
    this.buyingPackId,
    this.bought,
    this.refusal,
  });

  /// The pack being bought right now; null when nothing is.
  final String? buyingPackId;

  /// The last purchase that went through.
  final AnalysisCreditPurchase? bought;

  /// Why the last purchase did not; null once one does.
  final AnalysisCreditPurchaseRefusal? refusal;

  bool get isBuying => buyingPackId != null;
}

/// Buys AI analysis credit packs from the wallet balance (EG-807).
///
/// Each pack keeps its idempotency key until the server has answered it one
/// way or the other, so a purchase retried after a lost answer is the same
/// purchase — bought once — rather than a second one.
@riverpod
class AnalysisCreditPurchaseController
    extends _$AnalysisCreditPurchaseController {
  final _keys = <String, String>{};

  @override
  AnalysisCreditPurchaseState build() {
    // Listened, not read at the call: an autoDispose use case with no one
    // listening would be disposed mid-purchase.
    ref.listen(buyAnalysisCreditPackUseCaseProvider, (_, _) {});

    return const AnalysisCreditPurchaseState();
  }

  /// Buys [pack]; true once it is bought.
  Future<bool> buy(AnalysisCreditPack pack) async {
    if (state.isBuying) return false;

    final key = _keys[pack.id] ??= newIdempotencyKey();

    state = AnalysisCreditPurchaseState(
      buyingPackId: pack.id,
      bought: state.bought,
    );

    try {
      final bought = await ref
          .read(buyAnalysisCreditPackUseCaseProvider)
          .call(pack, idempotencyKey: key);

      _keys.remove(pack.id);

      if (!ref.mounted) return true;

      state = AnalysisCreditPurchaseState(bought: bought);
      ref
        ..invalidate(analysisCreditsProvider)
        ..invalidate(walletBalanceProvider)
        ..invalidate(walletTransactionsProvider);

      return true;
    } on AnalysisCreditPurchaseException catch (error) {
      // An answer that never came may still have bought the pack: the key is
      // kept for the retry. Any refusal is final, and the next try is new.
      if (error.reason != .failed) _keys.remove(pack.id);

      if (ref.mounted) {
        state = AnalysisCreditPurchaseState(refusal: error.reason);
      }

      return false;
    } on Object {
      if (ref.mounted) {
        state = const AnalysisCreditPurchaseState(refusal: .failed);
      }

      return false;
    }
  }

  /// Forgets the outcome of the last purchase, as a closed dialog does.
  void clear() => state = const AnalysisCreditPurchaseState();
}

/// A fresh client-made key for one purchase: 32 hex digits from a secure
/// source, well inside what the server accepts.
String newIdempotencyKey() {
  final random = Random.secure();

  return List.generate(
    16,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}
