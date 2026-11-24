import 'package:playchess2earn/src/features/fair_play/data/api/fair_play_consent_api.dart';
import 'package:playchess2earn/src/features/fair_play/data/mappers/fair_play_consent_mapper.dart';
import 'package:playchess2earn/src/features/fair_play/data/models/fair_play_consent.dart';
import 'package:playchess2earn/src/features/fair_play/domain/entities/fair_play_consent.dart';
import 'package:playchess2earn/src/features/fair_play/domain/repositories/fair_play_consent_repository.dart';

class FairPlayConsentRepositoryImpl implements FairPlayConsentRepository {
  FairPlayConsentRepositoryImpl({required this._api});

  final FairPlayConsentApi _api;

  @override
  Future<FairPlayConsent> getMine() async {
    final model = await _api.getMine();

    return fairPlayConsentModelToEntity(model);
  }

  @override
  Future<FairPlayConsent> grant({
    required FairPlayConsentScope scope,
    required int version,
  }) async {
    final model = await _api.grant(
      FairPlayConsentGrantModel(
        scope: encodeFairPlayConsentScope(scope),
        version: version,
      ),
    );

    return fairPlayConsentModelToEntity(model);
  }

  @override
  Future<FairPlayConsent> withdraw(FairPlayConsentScope scope) async {
    final model = await _api.withdraw(encodeFairPlayConsentScope(scope).name);

    return fairPlayConsentModelToEntity(model);
  }
}
