import 'package:playchess2earn/src/features/user/domain/repositories/user_repository.dart';

class ChangePasswordUseCase {
  const ChangePasswordUseCase({required this._userRepository});

  final UserRepository _userRepository;

  Future<void> call({required String token, required String password}) =>
      _userRepository.changePassword(token: token, password: password);
}
