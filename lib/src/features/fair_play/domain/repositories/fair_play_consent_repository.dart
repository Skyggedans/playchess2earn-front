import 'package:playchess2earn/src/features/fair_play/domain/entities/fair_play_consent.dart';

abstract interface class FairPlayConsentRepository {
  /// The signed-in player's record.
  Future<FairPlayConsent> getMine();

  /// Records consent to [version] of [scope]; answers the record as it now is.
  Future<FairPlayConsent> grant({
    required FairPlayConsentScope scope,
    required int version,
  });

  /// Withdraws consent to [scope]; answers the record as it now is.
  Future<FairPlayConsent> withdraw(FairPlayConsentScope scope);
}
