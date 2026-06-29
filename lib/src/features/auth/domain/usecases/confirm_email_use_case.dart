import 'package:playchess2earn/src/features/user/domain/repositories/user_repository.dart';

class ConfirmEmailUseCase {
  const ConfirmEmailUseCase({required this._userRepository});

  final UserRepository _userRepository;

  Future<void> call({required String token}) =>
      _userRepository.confirmEmail(token: token);
}
