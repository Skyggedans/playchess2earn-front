import 'package:freezed_annotation/freezed_annotation.dart';

part 'analysis_credits.freezed.dart';

/// One pack of AI analysis credits on sale, priced off the wallet's USD
/// balance (EG-807). The prices come from the server, never from this build.
@Freezed(fromJson: false, toJson: false)
abstract class AnalysisCreditPack with _$AnalysisCreditPack {
  const factory AnalysisCreditPack({
    required String id,
    required int credits,
    required double priceUsd,
  }) = _AnalysisCreditPack;
}

/// The player's AI analysis credits and the packs on sale. A credit unlocks
/// one finished round's AI summary and [questionsPerCredit] coach questions.
@Freezed(fromJson: false, toJson: false)
abstract class AnalysisCredits with _$AnalysisCredits {
  const factory AnalysisCredits({
    required int balance,
    required int questionsPerCredit,
    required List<AnalysisCreditPack> packs,
  }) = _AnalysisCredits;
}

/// What a purchase left: the credits now, and the wallet's available money.
/// [isReplayed] is a purchase the server had already made under the same key.
@Freezed(fromJson: false, toJson: false)
abstract class AnalysisCreditPurchase with _$AnalysisCreditPurchase {
  const factory AnalysisCreditPurchase({
    required int balance,
    required int credits,
    required double priceUsd,
    required double availableUsd,
    required bool isReplayed,
  }) = _AnalysisCreditPurchase;
}

/// Why the server would not sell a pack. Each one has its own way out.
enum AnalysisCreditPurchaseRefusal {
  /// The wallet's available balance is short of the price — a deposit helps.
  insufficientFunds,

  /// A timeout or a self-exclusion the player set pauses the money side.
  paused,

  /// The account is locked.
  accountLocked,

  /// The pack is no longer on sale.
  packUnavailable,

  /// Anything else — the network included.
  failed,
}

/// The server refused a purchase; nothing was charged.
class AnalysisCreditPurchaseException implements Exception {
  const AnalysisCreditPurchaseException(this.reason);

  final AnalysisCreditPurchaseRefusal reason;

  @override
  String toString() => 'AnalysisCreditPurchaseException(${reason.name})';
}
