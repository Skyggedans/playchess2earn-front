import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/core/telegram/providers.dart';
import 'package:playchess2earn/src/features/auth/data/api/auth_api.dart';
import 'package:playchess2earn/src/features/auth/data/datasources/eip1193/eip1193.dart'
    if (dart.library.js_interop) 'package:playchess2earn/src/features/auth/data/datasources/eip1193/eip1193_web.dart';
import 'package:playchess2earn/src/features/auth/data/datasources/google_signin_datasource.dart';
import 'package:playchess2earn/src/features/auth/data/datasources/telegram_signin_datasource.dart';
import 'package:playchess2earn/src/features/auth/data/datasources/wallet_signin_datasource.dart';
import 'package:playchess2earn/src/features/auth/data/network/auth_error_mapper.dart';
import 'package:playchess2earn/src/features/auth/data/repositories/google_signin_repository_impl.dart';
import 'package:playchess2earn/src/features/auth/data/repositories/telegram_signin_repository_impl.dart';
import 'package:playchess2earn/src/features/auth/data/repositories/wallet_signin_repository_impl.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/google_signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/telegram_signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/wallet_signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/change_password_use_case.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/confirm_email_use_case.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/get_current_user_use_case.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/request_password_reset_use_case.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/resend_confirmation_use_case.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/sign_in_with_google_use_case.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/sign_in_with_password_use_case.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/sign_in_with_telegram_use_case.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/sign_in_with_wallet_use_case.dart';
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
  );
}

/// Whether a browser wallet is present, as an overridable provider rather than
/// a direct call: the underlying check is a conditional-import free function, so
/// a widget test could not otherwise exercise the "no wallet installed" branch.
@riverpod
bool isWalletAvailable(Ref ref) => hasInjectedProvider();

@riverpod
WalletSignInRepository walletSignInRepository(Ref ref) {
  // The unauthenticated client: this IS how a session is obtained, so there is
  // no token to attach yet.
  return WalletSignInRepositoryImpl(
    WalletSignInDataSource(
      AuthApi(ref.read(dioProvider), baseUrl: AppConfig.baseurl),
    ),
  );
}

@riverpod
TelegramSignInRepository telegramSignInRepository(Ref ref) {
  // The unauthenticated client, as for the wallet: this is how the session is
  // obtained.
  return TelegramSignInRepositoryImpl(
    TelegramSignInDataSource(
      AuthApi(ref.read(dioProvider), baseUrl: AppConfig.baseurl),
    ),
  );
}

@riverpod
SignInWithTelegramUseCase signInWithTelegramUseCase(Ref ref) {
  return SignInWithTelegramUseCase(
    telegramSignInRepository: ref.read(telegramSignInRepositoryProvider),
    tokenRepository: ref.read(tokenRepositoryProvider),
  );
}

@riverpod
SignInWithWalletUseCase signInWithWalletUseCase(Ref ref) {
  return SignInWithWalletUseCase(
    walletSignInRepository: ref.read(walletSignInRepositoryProvider),
    tokenRepository: ref.read(tokenRepositoryProvider),
  );
}

@riverpod
SignInWithGoogleUseCase signInWithGoogleUseCase(Ref ref) {
  return SignInWithGoogleUseCase(
    googleSignInRepository: ref.read(googleSignInRepositoryProvider),
    tokenRepository: ref.read(tokenRepositoryProvider),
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

@riverpod
RequestPasswordResetUseCase requestPasswordResetUseCase(Ref ref) {
  return RequestPasswordResetUseCase(
    userRepository: ref.read(userRepositoryProvider),
  );
}

@riverpod
ChangePasswordUseCase changePasswordUseCase(Ref ref) {
  return ChangePasswordUseCase(
    userRepository: ref.read(userRepositoryProvider),
  );
}

@riverpod
ResendConfirmationUseCase resendConfirmationUseCase(Ref ref) {
  return ResendConfirmationUseCase(
    userRepository: ref.read(userRepositoryProvider),
  );
}

@Riverpod(keepAlive: true)
class AuthController extends _$AuthController {
  /// [AsyncValue.guard] with the error translated into an [AuthException].
  ///
  /// Only the two `/auth/*` endpoints had a data source that mapped their
  /// errors; sign-up, confirmation, resend and password reset go out through the
  /// user feature's data source, which lets `DioException` through untouched. So
  /// every page downstream saw one opaque error and printed one generic message
  /// — "couldn't create your account" for a duplicate e-mail, "this link has
  /// expired" for a dropped connection.
  ///
  /// Doing it here rather than in `UserRemoteDataSource` keeps the mapping with
  /// the feature that defines the vocabulary, and out of a feature that has no
  /// business knowing about [AuthException].
  Future<AsyncValue<void>> _guard(Future<void> Function() action) async {
    try {
      await action();

      return const AsyncData(null);
    } catch (error, stackTrace) {
      return AsyncError(AuthErrorMapper.map(error), stackTrace);
    }
  }

  Future<AsyncValue<void>> signUp(
    String userName,
    String email,
    String password,
  ) async {
    return _guard(
      () => ref
          .read(signUpWithPasswordUseCaseProvider)
          .call(userName, email, password),
    );
  }

  /// Requests a password-reset email. Kept off the global [state] for the same
  /// reason as [signInWithPassword]: this is a standalone operation, not a
  /// session change.
  Future<AsyncValue<void>> requestPasswordReset(String email) async {
    return _guard(
      () => ref.read(requestPasswordResetUseCaseProvider).call(email),
    );
  }

  Future<AsyncValue<void>> changePassword(String token, String password) async {
    return _guard(
      () => ref
          .read(changePasswordUseCaseProvider)
          .call(token: token, password: password),
    );
  }

  /// Confirms the account behind an e-mail verification [token]. Kept off the
  /// global [state] (like the other standalone auth operations): the caller —
  /// the `/emailconfirm/:token` landing — reads the returned [AsyncValue] to
  /// drive its verifying/verified/expired states.
  Future<AsyncValue<void>> confirmEmail(String token) async {
    return _guard(
      () => ref.read(confirmEmailUseCaseProvider).call(token: token),
    );
  }

  /// Re-sends the account confirmation e-mail to [email] (the post-signup gate's
  /// "Resend email" control).
  Future<AsyncValue<void>> resendConfirmation(String email) async {
    return _guard(
      () => ref.read(resendConfirmationUseCaseProvider).call(email),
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
    final result = await _guard(() async {
      await ref
          .read(signInWithPasswordUseCaseProvider)
          .call(userName, password);
    });

    await _reloadAccessTokenState();

    return result;
  }

  Future<AsyncValue<void>> signInWallet() async {
    final result = await _guard(() async {
      await ref.read(signInWithWalletUseCaseProvider).call();
    });

    await _reloadAccessTokenState();

    return result;
  }

  Future<AsyncValue<void>> signInGoogle() async {
    final result = await _guard(() async {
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

    if (accessToken == null) {
      await _signInWithTelegramLaunch();

      return null;
    }

    return await ref.read(getCurrentUserUseCaseProvider).call();
  }

  /// Inside the Telegram Mini App, opening the app is the whole sign-in
  /// (EG-849): with no session on the device, the launch's `initData` is
  /// redeemed here, and the token reload rebuilds this controller signed in.
  /// Google's OAuth would refuse to run in Telegram's webview anyway.
  ///
  /// A refusal leaves a guest, never an error: the lobby still works, and the
  /// next launch carries fresh `initData`. Nothing reloads then, so it cannot
  /// loop.
  Future<void> _signInWithTelegramLaunch() async {
    final initData = ref.read(telegramInitDataProvider);

    if (initData == null) return;

    final result = await _guard(
      () => ref.read(signInWithTelegramUseCaseProvider).call(initData),
    );

    if (result.hasError) return;

    ref.invalidate(accessTokenStateProvider);
  }
}
