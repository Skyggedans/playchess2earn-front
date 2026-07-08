import 'package:playchess2earn/src/features/settings/domain/repositories/sessions_repository.dart';

class RevokeSessionUseCase {
  const RevokeSessionUseCase({required this._repository});

  final SessionsRepository _repository;

  Future<void> call({required String id}) => _repository.revoke(id: id);
}
