import 'package:flutter/foundation.dart';

/// Where the player stands on one finished round's AI analysis (EG-807): a
/// credit unlocks its AI summary and [questionsPerCredit] coach questions,
/// and each further credit adds as many once they are used.
@immutable
class AnalysisUnlock {
  const AnalysisUnlock({
    required this.isUnlocked,
    required this.questionsLeft,
    required this.creditBalance,
    required this.questionsPerCredit,
  });

  final bool isUnlocked;

  /// Coach questions left on the round; 0 while it is locked.
  final int questionsLeft;

  /// The player's AI analysis credits.
  final int creditBalance;
  final int questionsPerCredit;

  /// Unlocked, with every question used — more cost a credit.
  bool get areQuestionsExhausted => isUnlocked && questionsLeft == 0;

  @override
  bool operator ==(Object other) =>
      other is AnalysisUnlock &&
      other.isUnlocked == isUnlocked &&
      other.questionsLeft == questionsLeft &&
      other.creditBalance == creditBalance &&
      other.questionsPerCredit == questionsPerCredit;

  @override
  int get hashCode =>
      Object.hash(isUnlocked, questionsLeft, creditBalance, questionsPerCredit);

  @override
  String toString() =>
      'AnalysisUnlock(unlocked: $isUnlocked, left: $questionsLeft, '
      'credits: $creditBalance)';
}

/// Why the server would not spend a credit on the round.
enum AnalysisUnlockRefusal {
  /// No credit left — the packs are the way out.
  noCredits,
  signedOut,
  notFound,
  gameNotFinished,
  analysisNotReady,

  /// The AI analysis is switched off on the server.
  unavailable,

  /// Anything else — the network included.
  failed,
}

/// The server refused to spend a credit on the round; nothing was spent.
class AnalysisUnlockException implements Exception {
  const AnalysisUnlockException(this.reason);

  final AnalysisUnlockRefusal reason;

  @override
  String toString() => 'AnalysisUnlockException(${reason.name})';
}
