import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';

/// Where the identity check stands between this account and a withdrawal
/// (EG-843). Each has its own way out, so each gets its own screen: a check to
/// take, a decision to wait for, a refusal to talk to support about.
enum WithdrawalKycGate {
  /// Not started, or photos added and never sent: the check is to be taken.
  required,

  /// Sent and waiting for a person to decide.
  inReview,

  /// Decided against.
  rejected,
}

/// The gate a refusal code names, or null when [code] is not one of the three
/// identity refusals the server codes by the check's status.
WithdrawalKycGate? withdrawalKycGateOfCode(String? code) => switch (code) {
  'KYC_REQUIRED' => .required,
  'KYC_IN_REVIEW' => .inReview,
  'KYC_REJECTED' => .rejected,
  _ => null,
};

/// The server refused a code request or a withdrawal for want of an approved
/// identity check — a 403, before any code was sent or money reserved.
class WithdrawalKycException implements Exception {
  const WithdrawalKycException(this.gate);

  final WithdrawalKycGate gate;

  @override
  String toString() => 'WithdrawalKycException($gate)';
}

extension WalletWithdrawalQuoteKycGate on WalletWithdrawalQuote {
  /// The identity gate this quote puts in front of the form, or null when the
  /// form may open.
  ///
  /// A verified account has none. Otherwise a refusal coded by the check
  /// decides it, and failing that an allowance in force with nothing in it —
  /// the default, where no money leaves before the check. A positive allowance
  /// still opens the form; an absent one means the rule is switched off.
  WithdrawalKycGate? get kycGate {
    if (isVerified || verificationStatus == .approved) return null;

    if (!areWithdrawalsEnabled) return null;

    final coded = withdrawalKycGateOfCode(rejectionCode);

    if (coded != null) return coded;

    final allowance = unverifiedAllowanceUsd;
    final isBarred =
        isVerificationRequired || (allowance != null && allowance <= 0);

    if (!isBarred) return null;

    return withdrawalKycGateOfStatus(verificationStatus);
  }
}

/// The gate an unverified account meets, by where its check stands: the same
/// split the server codes its 403 by.
WithdrawalKycGate withdrawalKycGateOfStatus(WalletVerificationStatus? status) =>
    switch (status) {
      .inReview => .inReview,
      .rejected => .rejected,
      _ => .required,
    };
