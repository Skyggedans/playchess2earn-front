import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/change_password_use_case.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/request_password_reset_use_case.dart';
import 'package:playchess2earn/src/features/auth/domain/usecases/resend_confirmation_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/user_repository.dart';

/// Records the reset/change-password/resend calls; every other member is unused
/// here.
class _FakeUserRepository implements UserRepository {
  String? resetEmail;
  String? resendEmail;
  ({String token, String password})? changeArgs;

  @override
  Future<void> resetPassword(String email) async {
    resetEmail = email;
  }

  @override
  Future<void> resendConfirmation(String email) async {
    resendEmail = email;
  }

  @override
  Future<void> changePassword({
    required String token,
    required String password,
  }) async {
    changeArgs = (token: token, password: password);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());

  @override
  Future<User> getById(int id) => throw UnimplementedError();

  @override
  Future<User> getCurrent() => throw UnimplementedError();

  @override
  Future<void> create({
    required String email,
    required String nickname,
    required String password,
  }) => throw UnimplementedError();

  @override
  Future<void> confirmEmail({required String token}) =>
      throw UnimplementedError();

  @override
  Future<void> update({
    required String nickname,
    String? country,
    String? bio,
    String? firstName,
    String? lastName,
  }) => throw UnimplementedError();

  @override
  Future<void> delete() => throw UnimplementedError();
}

void main() {
  test(
    'RequestPasswordResetUseCase forwards the email to the repository',
    () async {
      final repo = _FakeUserRepository();

      await RequestPasswordResetUseCase(
        userRepository: repo,
      ).call('alex@x.com');

      expect(repo.resetEmail, 'alex@x.com');
    },
  );

  test('ChangePasswordUseCase forwards the token and password', () async {
    final repo = _FakeUserRepository();

    await ChangePasswordUseCase(
      userRepository: repo,
    ).call(token: 'reset-token', password: 'Abcdef12');

    expect(repo.changeArgs?.token, 'reset-token');
    expect(repo.changeArgs?.password, 'Abcdef12');
  });

  test(
    'ResendConfirmationUseCase forwards the email to the repository',
    () async {
      final repo = _FakeUserRepository();

      await ResendConfirmationUseCase(userRepository: repo).call('bob@x.com');

      expect(repo.resendEmail, 'bob@x.com');
    },
  );
}
