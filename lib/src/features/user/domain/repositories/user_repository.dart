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

  Future<void> update({
    required String nickname,
    required String country,
    required String bio,
    required String firstName,
    required String lastName,
  });

  Future<void> delete();

  Future<void> resetPassword(String email);

  Future<void> changePassword(String password);
}
