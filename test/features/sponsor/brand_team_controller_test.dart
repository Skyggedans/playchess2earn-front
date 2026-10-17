import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/sponsor/application/brand_team_controller.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import 'sponsor_fakes.dart';

/// A team change answers with the whole brand, so the controller drops it
/// straight into the brand the page is watching. What it must not do is read
/// the brand a second time.
void main() {
  late FakeSponsorRepository repository;
  late ProviderContainer container;

  Future<void> start() async {
    repository = FakeSponsorRepository();
    container = ProviderContainer(
      overrides: [
        sponsorRepositoryProvider.overrideWith((ref) => repository),
        currentUserProvider.overrideWith(
          (ref) async => const User(id: 1, nickname: 'm.lindqvist'),
        ),
      ],
    );
    addTearDown(container.dispose);

    // Somebody is watching the brand and the controller, as the page is.
    container.listen(brandProvider('nordwing'), (_, _) {});
    container.listen(brandTeamControllerProvider('nordwing'), (_, _) {});

    await container.read(brandProvider('nordwing').future);
  }

  const joiner = BrandMember(
    userId: 2,
    nickname: 'a.berg',
    role: .analyst,
    isBilling: false,
  );

  test('the brand a team change answers with replaces the one held', () async {
    await start();

    repository.nextTeamBrand = brandFixture(
      members: [...brandFixture().members, joiner],
    );

    await container
        .read(brandTeamControllerProvider('nordwing').notifier)
        .add('a.berg', .analyst);

    final held = container.read(brandProvider('nordwing')).requireValue;

    expect(held.members.map((m) => m.nickname), ['m.lindqvist', 'a.berg']);
    expect(repository.teamCalls, ['add:a.berg:analyst']);
  });

  test('the brand is not read again after a change', () async {
    await start();

    repository.nextTeamBrand = brandFixture(members: [joiner]);

    await container
        .read(brandTeamControllerProvider('nordwing').notifier)
        .changeRole(2, .finance);

    expect(repository.brandCalls, ['nordwing']);
  });

  test('a change reads the cabinet list and the budget again', () async {
    await start();

    container.listen(myBrandsProvider, (_, _) {});
    container.listen(brandBudgetProvider('nordwing'), (_, _) {});
    await container.read(myBrandsProvider.future);
    await container.read(brandBudgetProvider('nordwing').future);

    repository.nextTeamBrand = brandFixture(members: [joiner]);

    await container
        .read(brandTeamControllerProvider('nordwing').notifier)
        .makeBilling(2);
    await container.read(myBrandsProvider.future);
    await container.read(brandBudgetProvider('nordwing').future);

    expect(repository.myBrandsCalls, 2);
    expect(repository.budgetCalls, 2);
  });

  test('removing and making billing go to their own calls', () async {
    await start();

    final notifier = container.read(
      brandTeamControllerProvider('nordwing').notifier,
    );

    await notifier.makeBilling(2);
    await notifier.remove(2);

    expect(repository.teamCalls, ['billing:2', 'remove:2']);
  });

  test('a refusal reaches the caller and leaves the brand as it was', () async {
    await start();

    repository.failTeamNext = StateError('409');

    await expectLater(
      container
          .read(brandTeamControllerProvider('nordwing').notifier)
          .remove(1),
      throwsStateError,
    );

    final held = container.read(brandProvider('nordwing')).requireValue;

    expect(held.members.map((m) => m.nickname), ['m.lindqvist']);
  });
}
