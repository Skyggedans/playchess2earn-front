import 'package:playchess2earn/src/features/fair_play/domain/entities/fair_play_consent.dart';
import 'package:playchess2earn/src/features/fair_play/domain/repositories/fair_play_consent_repository.dart';

/// The consent record of a player who agreed to version 1 of the fair-play
/// checks (EG-825).
final consentedFixture = FairPlayConsent(
  currentVersion: 1,
  proctoring: FairPlayGrant(version: 1, grantedAt: DateTime(2026, 11, 24, 9)),
);

/// The record of a player who never agreed.
const notConsentedFixture = FairPlayConsent(currentVersion: 1);

/// A consent repository that answers from memory and records what it was
/// asked.
///
/// [readFailure] fails every read, persistently: Riverpod retries a rejected
/// provider, and a one-shot failure would settle into data. [writeFailure]
/// fails every grant and withdrawal the same way.
class FakeFairPlayConsentRepository implements FairPlayConsentRepository {
  FakeFairPlayConsentRepository({
    FairPlayConsent? initial,
    this.readFailure,
    this.writeFailure,
  }) : consent = initial ?? notConsentedFixture;

  FairPlayConsent consent;

  final Object? readFailure;
  final Object? writeFailure;

  int reads = 0;
  final grants = <(FairPlayConsentScope, int)>[];
  final withdrawals = <FairPlayConsentScope>[];

  @override
  Future<FairPlayConsent> getMine() async {
    reads++;

    if (readFailure case final error?) throw error;

    return consent;
  }

  @override
  Future<FairPlayConsent> grant({
    required FairPlayConsentScope scope,
    required int version,
  }) async {
    grants.add((scope, version));

    if (writeFailure case final error?) throw error;

    consent = FairPlayConsent(
      currentVersion: consent.currentVersion,
      proctoring: scope == .proctoring
          ? FairPlayGrant(version: version, grantedAt: DateTime(2026, 11, 24))
          : consent.proctoring,
      arena: consent.arena,
    );

    return consent;
  }

  @override
  Future<FairPlayConsent> withdraw(FairPlayConsentScope scope) async {
    withdrawals.add(scope);

    if (writeFailure case final error?) throw error;

    consent = FairPlayConsent(
      currentVersion: consent.currentVersion,
      arena: consent.arena,
    );

    return consent;
  }
}
