import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'brand_team_controller.g.dart';

/// Team changes for one brand.
///
/// Each call asks the server and puts the brand it answers with into
/// `brandProvider(slug)` — no second read. A refusal is rethrown untouched, so
/// the caller can show the server's own sentence.
@riverpod
class BrandTeamController extends _$BrandTeamController {
  @override
  void build(String slug) {}

  Future<void> add(String nickname, SponsorRole role) async {
    throw UnimplementedError();
  }

  Future<void> changeRole(int userId, SponsorRole role) async {
    throw UnimplementedError();
  }

  Future<void> remove(int userId) async {
    throw UnimplementedError();
  }

  Future<void> makeBilling(int userId) async {
    throw UnimplementedError();
  }
}
