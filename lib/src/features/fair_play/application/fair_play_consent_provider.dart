import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/fair_play/data/api/fair_play_consent_api.dart';
import 'package:playchess2earn/src/features/fair_play/data/repositories/fair_play_consent_repository_impl.dart';
import 'package:playchess2earn/src/features/fair_play/domain/entities/fair_play_consent.dart';
import 'package:playchess2earn/src/features/fair_play/domain/repositories/fair_play_consent_repository.dart';
import 'package:playchess2earn/src/features/fair_play/domain/usecases/get_fair_play_consent_use_case.dart';
import 'package:playchess2earn/src/features/fair_play/domain/usecases/grant_fair_play_consent_use_case.dart';
import 'package:playchess2earn/src/features/fair_play/domain/usecases/withdraw_fair_play_consent_use_case.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'fair_play_consent_provider.g.dart';

/// A consent is the player's own record, so every call carries the JWT.
@riverpod
FairPlayConsentRepository fairPlayConsentRepository(Ref ref) =>
    FairPlayConsentRepositoryImpl(
      api: FairPlayConsentApi(
        ref.watch(authorizedDioProvider),
        baseUrl: AppConfig.baseurl,
      ),
    );

// Watched, not read: an autoDispose repository read once would lose its
// listener and could be torn down under the request in flight.
@riverpod
GetFairPlayConsentUseCase getFairPlayConsentUseCase(Ref ref) =>
    GetFairPlayConsentUseCase(
      repository: ref.watch(fairPlayConsentRepositoryProvider),
    );

@riverpod
GrantFairPlayConsentUseCase grantFairPlayConsentUseCase(Ref ref) =>
    GrantFairPlayConsentUseCase(
      repository: ref.watch(fairPlayConsentRepositoryProvider),
    );

@riverpod
WithdrawFairPlayConsentUseCase withdrawFairPlayConsentUseCase(Ref ref) =>
    WithdrawFairPlayConsentUseCase(
      repository: ref.watch(fairPlayConsentRepositoryProvider),
    );

/// The player's consent record, as Settings shows it.
@riverpod
Future<FairPlayConsent> fairPlayConsent(Ref ref) =>
    ref.watch(getFairPlayConsentUseCaseProvider).call();
