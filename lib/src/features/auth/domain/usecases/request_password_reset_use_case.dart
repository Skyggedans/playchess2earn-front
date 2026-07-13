import 'package:playchess2earn/src/features/user/domain/repositories/user_repository.dart';

class RequestPasswordResetUseCase {
  const RequestPasswordResetUseCase({required this._userRepository});

  final UserRepository _userRepository;

  Future<void> call(String email) => _userRepository.resetPassword(email);
}
