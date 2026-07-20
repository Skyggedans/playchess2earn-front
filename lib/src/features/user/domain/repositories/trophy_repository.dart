import 'package:playchess2earn/src/features/user/domain/entities/trophy.dart';

abstract interface class TrophyRepository {
  /// Every trophy for [userId], in catalog order — including locked ones.
  Future<List<Trophy>> getTrophies(int userId);
}
