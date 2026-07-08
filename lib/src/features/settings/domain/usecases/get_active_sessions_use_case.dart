import 'package:playchess2earn/src/features/settings/domain/entities/active_session.dart';
import 'package:playchess2earn/src/features/settings/domain/repositories/sessions_repository.dart';

class GetActiveSessionsUseCase {
  const GetActiveSessionsUseCase({required this._repository});

  final SessionsRepository _repository;

  Future<List<ActiveSession>> call() => _repository.getSessions();
}
