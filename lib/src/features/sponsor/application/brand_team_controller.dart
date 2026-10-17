import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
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

  Future<void> add(String nickname, SponsorRole role) async => _keep(
    await ref.read(addBrandMemberUseCaseProvider)(slug, nickname, role),
  );

  Future<void> changeRole(int userId, SponsorRole role) async => _keep(
    await ref.read(changeBrandMemberRoleUseCaseProvider)(slug, userId, role),
  );

  Future<void> remove(int userId) async =>
      _keep(await ref.read(removeBrandMemberUseCaseProvider)(slug, userId));

  Future<void> makeBilling(int userId) async =>
      _keep(await ref.read(setBillingMemberUseCaseProvider)(slug, userId));

  void _keep(Brand brand) {
    ref.read(brandProvider(slug).notifier).replace(brand);

    // The cabinet list carries the viewer's role and the budget card names the
    // billing holder, so both read again.
    ref.invalidate(myBrandsProvider);
    ref.invalidate(brandBudgetProvider(slug));
  }
}
