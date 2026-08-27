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

  /// Stores a new avatar and returns its URL.
  ///
  /// [contentType] must be sniffed from [bytes] rather than guessed from the
  /// filename: the server checks the declared type against the first bytes and
  /// refuses a claim that does not match.
  Future<String> uploadAvatar({
    required List<int> bytes,
    required String filename,
    required String contentType,
  });

  Future<void> removeAvatar();

  Future<void> resetPassword(String email);

  Future<void> changePassword({
    required String token,
    required String password,
  });
}
