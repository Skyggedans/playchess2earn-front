import 'package:playchess2earn/src/features/user/domain/repositories/user_repository.dart';

class SignUpWithPasswordUseCase {
  const SignUpWithPasswordUseCase({required UserRepository userRepository})
    : _userRepository = userRepository;

  final UserRepository _userRepository;

  Future<void> call(String userName, String email, String password) {
    return _userRepository.create(
      email: email,
      nickname: userName,
      password: password,
    );
  }
}
