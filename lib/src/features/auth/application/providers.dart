import 'package:playchess2earn/src/features/auth/data/datasources/google_signin_datasource.dart';
import 'package:playchess2earn/src/features/auth/data/repositories/google_signin_repository_impl.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/google_signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/confirm_email_use_case.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/get_current_user_use_case.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/sign_in_with_google_use_case.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/sign_in_with_password_use_case.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/sign_up_with_password_use_case.dart';
import 'package:playchess2earn/src/features/shared/application/providers.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'session_providers.dart';

export 'session_providers.dart';

part 'providers.g.dart';

@riverpod
GoogleSignInRepository googleSignInRepository(Ref ref) {
  return GoogleSignInRepositoryImpl(GoogleSignInDataSource());
}

@riverpod
SignInWithPasswordUseCase signInWithPasswordUseCase(Ref ref) {
  return SignInWithPasswordUseCase(
    signInRepository: ref.read(signInRepositoryProvider),
    tokenRepository: ref.read(tokenRepositoryProvider),
    userRepository: ref.read(userRepositoryProvider),
  );
}

@riverpod
SignInWithGoogleUseCase signInWithGoogleUseCase(Ref ref) {
  return SignInWithGoogleUseCase(
    googleSignInRepository: ref.read(googleSignInRepositoryProvider),
    tokenRepository: ref.read(tokenRepositoryProvider),
    userRepository: ref.read(userRepositoryProvider),
  );
}

@riverpod
SignUpWithPasswordUseCase signUpWithPasswordUseCase(Ref ref) {
  return SignUpWithPasswordUseCase(
    userRepository: ref.read(userRepositoryProvider),
  );
}

@riverpod
GetCurrentUserUseCase getCurrentUserUseCase(Ref ref) {
  return GetCurrentUserUseCase(
    userRepository: ref.read(userRepositoryProvider),
  );
}

@riverpod
ConfirmEmailUseCase confirmEmailUseCase(Ref ref) {
  return ConfirmEmailUseCase(userRepository: ref.read(userRepositoryProvider));
}

@Riverpod(keepAlive: true)
class AuthController extends _$AuthController {
  Future<AsyncValue<void>> signUp(
    String userName,
    String email,
    String password,
  ) async {
    return AsyncValue.guard(
      () => ref
          .read(signUpWithPasswordUseCaseProvider)
          .call(userName, email, password),
    );
  }

  /// Performs a password sign-in and returns the outcome of *this* operation.
  ///
  /// The error is intentionally NOT written into the global [state]: a failed
  /// sign-in attempt must not turn the app-wide "current user" provider into an
  /// error state (which would churn dependents and tear down the sign-in
  /// dialog). The global [state] only ever reflects the session, reloaded from
  /// the persisted tokens below.
  Future<AsyncValue<void>> signInWithPassword(
    String userName,
    String password,
  ) async {
    final result = await AsyncValue.guard(() async {
      await ref
          .read(signInWithPasswordUseCaseProvider)
          .call(userName, password);
    });

    await _reloadAccessTokenState();

    return result;
  }

  Future<AsyncValue<void>> signInGoogle() async {
    final result = await AsyncValue.guard(() async {
      await ref.read(signInWithGoogleUseCaseProvider).call();
    });

    await _reloadAccessTokenState();

    return result;
  }

  Future<void> signOut() async {
    await ref.read(signOutUseCaseProvider).call();
    await _reloadAccessTokenState();
    state = const AsyncData(null);
  }

  Future<void> _reloadAccessTokenState() async {
    ref.invalidate(accessTokenStateProvider);
    await ref.read(accessTokenStateProvider.future);
  }

  @override
  FutureOr<User?> build() async {
    final accessToken = await ref.watch(accessTokenStateProvider.future);

    if (accessToken == null) return null;

    return await ref.read(getCurrentUserUseCaseProvider).call();
  }
}
