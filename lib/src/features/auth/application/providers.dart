import 'package:playchess2earn/src/features/auth/data/datasources/google_signin_datasource.dart';
import 'package:playchess2earn/src/features/auth/data/repositories/google_signin_repository_impl.dart';
import 'package:playchess2earn/src/features/auth/domain/repositories/google_signin_repository.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/confirm_email.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/get_current_user.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/sign_in_with_google.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/sign_in_with_password.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/sign_up_with_password.dart';
import 'package:playchess2earn/src/features/shared/application/providers.dart';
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
