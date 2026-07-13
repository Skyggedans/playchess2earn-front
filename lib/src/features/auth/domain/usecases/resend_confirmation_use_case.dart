import 'package:playchess2earn/src/features/user/domain/repositories/user_repository.dart';

class ResendConfirmationUseCase {
  const ResendConfirmationUseCase({required this._userRepository});

  final UserRepository _userRepository;

  Future<void> call(String email) => _userRepository.resendConfirmation(email);
}
