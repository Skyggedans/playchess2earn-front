import 'package:playchess2earn/src/features/settings/data/api/sessions_api.dart';
import 'package:playchess2earn/src/features/settings/data/mappers/active_session_mapper.dart';
import 'package:playchess2earn/src/features/settings/domain/entities/active_session.dart';
import 'package:playchess2earn/src/features/settings/domain/repositories/sessions_repository.dart';

class SessionsRepositoryImpl implements SessionsRepository {
  SessionsRepositoryImpl({required this._api});

  final SessionsApi _api;

  @override
  Future<List<ActiveSession>> getSessions() async {
    final models = await _api.getSessions();

    return models.map(activeSessionModelToEntity).toList();
  }

  @override
  Future<void> revoke({required String id}) async {
    await _api.revoke(id: id);
  }
}
