import 'package:playchess2earn/src/features/settings/domain/entities/active_session.dart';

abstract interface class SessionsRepository {
  Future<List<ActiveSession>> getSessions();

  Future<void> revoke({required String id});
}
