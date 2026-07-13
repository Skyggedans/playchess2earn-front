import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

abstract interface class UserRepository {
  Future<User> getById(int id);

  Future<User> getCurrent();

  Future<void> create({
    required String email,
    required String nickname,
    required String password,
  });

  Future<void> confirmEmail({required String token});

  Future<void> resendConfirmation(String email);

  Future<void> update({
    required String nickname,
    String? country,
    String? bio,
    String? firstName,
    String? lastName,
  });

  Future<void> delete();

  Future<void> resetPassword(String email);

  Future<void> changePassword({
    required String token,
    required String password,
  });
}
