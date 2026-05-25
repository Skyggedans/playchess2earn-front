import 'package:playchess2earn/src/features/user/domain/repositories/user_repository.dart';

class ConfirmEmailUseCase {
  const ConfirmEmailUseCase({required UserRepository userRepository})
    : _userRepository = userRepository;

  final UserRepository _userRepository;

  Future<void> call({required String token}) =>
      _userRepository.confirmEmail(token: token);
}
