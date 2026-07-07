import 'package:playchess2earn/src/features/user/domain/repositories/user_repository.dart';

/// Closes the signed-in user's account (the backend disables the user; games
/// and audit records stay).
class DeleteAccountUseCase {
  const DeleteAccountUseCase({required this._repository});

  final UserRepository _repository;

  Future<void> call() => _repository.delete();
}
