import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/auth/integration/auth_adapter.dart';
import 'package:playchess2earn/src/features/onboarding/data/api/onboarding_api.dart';
import 'package:playchess2earn/src/features/onboarding/data/datasources/onboarding_remote_datasource.dart';
import 'package:playchess2earn/src/features/onboarding/data/repositories/onboarding_repository_impl.dart';
import 'package:playchess2earn/src/features/onboarding/domain/entities/onboarding.dart';
import 'package:playchess2earn/src/features/onboarding/domain/enums/strength_level.dart';
import 'package:playchess2earn/src/features/onboarding/domain/repositories/onboarding_repository.dart';
import 'package:playchess2earn/src/features/onboarding/domain/usecases/complete_onboarding_use_case.dart';
import 'package:playchess2earn/src/features/onboarding/domain/usecases/get_onboarding_state_use_case.dart';
import 'package:playchess2earn/src/features/onboarding/domain/usecases/link_lichess_use_case.dart';
import 'package:playchess2earn/src/features/onboarding/domain/usecases/start_chesscom_link_use_case.dart';
import 'package:playchess2earn/src/features/onboarding/domain/usecases/verify_chesscom_link_use_case.dart';
import 'package:playchess2earn/src/features/settings/integration/settings_adapter.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'onboarding_providers.g.dart';

@riverpod
OnboardingRepository onboardingRepository(Ref ref) => OnboardingRepositoryImpl(
  remoteDataSource: OnboardingRemoteDataSource(
    OnboardingApi(ref.read(authorizedDioProvider), baseUrl: AppConfig.baseurl),
  ),
);

@riverpod
GetOnboardingStateUseCase getOnboardingStateUseCase(Ref ref) =>
    GetOnboardingStateUseCase(
      repository: ref.read(onboardingRepositoryProvider),
    );

@riverpod
LinkLichessUseCase linkLichessUseCase(Ref ref) =>
    LinkLichessUseCase(repository: ref.read(onboardingRepositoryProvider));

@riverpod
StartChessComLinkUseCase startChessComLinkUseCase(Ref ref) =>
    StartChessComLinkUseCase(
      repository: ref.read(onboardingRepositoryProvider),
    );

@riverpod
VerifyChessComLinkUseCase verifyChessComLinkUseCase(Ref ref) =>
    VerifyChessComLinkUseCase(
      repository: ref.read(onboardingRepositoryProvider),
    );

@riverpod
CompleteOnboardingUseCase completeOnboardingUseCase(Ref ref) =>
    CompleteOnboardingUseCase(
      repository: ref.read(onboardingRepositoryProvider),
    );

/// Any already-verified links for the signed-in user, so a resumed wizard can
/// restore the confirmation chip. Read by the wizard page on open.
@riverpod
Future<OnboardingState> onboardingState(Ref ref) =>
    ref.watch(getOnboardingStateUseCaseProvider).call();

/// Drives the wizard's backend calls. UI state (step, picks, toggles) lives in
/// the page via hooks; this only performs the async operations.
///
/// keepAlive because the page only ever `ref.read`s this notifier — that creates
/// no subscription, so an auto-disposed element is gone by the time a network
/// call returns, and touching [ref] afterwards (the current-user refresh in
/// [complete]) throws "cannot use Ref after dispose". That exception escaped
/// into the void and left the last wizard step doing nothing at all.
@Riverpod(keepAlive: true)
class OnboardingController extends _$OnboardingController {
  @override
  void build() {}

  Future<AsyncValue<LinkedAccount>> linkLichess() =>
      AsyncValue.guard(() => ref.read(linkLichessUseCaseProvider).call());

  Future<AsyncValue<ChessComChallenge>> startChessCom(String username) =>
      AsyncValue.guard(
        () => ref.read(startChessComLinkUseCaseProvider).call(username),
      );

  Future<AsyncValue<ChessComVerifyResult>> verifyChessCom() => AsyncValue.guard(
    () => ref.read(verifyChessComLinkUseCaseProvider).call(),
  );

  /// Finish onboarding (seed + mark done), store the "Spectators can see me"
  /// default when the player turned it on, then refresh the signed-in user so
  /// the router's onboarding gate re-evaluates and releases the wizard before
  /// the caller navigates on.
  Future<AsyncValue<void>> complete({
    StrengthLevel? level,
    bool isShownToSpectators = false,
  }) async {
    final result = await AsyncValue.guard(
      () => ref.read(completeOnboardingUseCaseProvider).call(level: level),
    );

    if (result.hasValue) {
      // The gate keeps a player out of Settings until the wizard is done, so
      // their row still holds the server's Off: only an On writes anything.
      if (isShownToSpectators) {
        try {
          await saveShownToSpectators(ref, isShown: true);
        } catch (_) {
          // The settings could not be read, so the player stays hidden from
          // spectators — the private side — and Settings → Game still offers
          // the switch. A finished onboarding must not read as a failure that
          // asks for a second complete.
        }
      }

      refreshCurrentUser(ref);

      await ref.read(currentUserProvider.future);
    }

    return result;
  }
}
