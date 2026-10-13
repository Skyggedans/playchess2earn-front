import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_person_actions.dart';

import 'sponsor_fakes.dart';

const _person = SponsorPerson(
  userId: 152,
  nickname: 'm.lindqvist',
  role: .owner,
  acceptsMessages: true,
);

BrandSummary _membership(SponsorRole role, {String slug = 'nordwing'}) =>
    brandSummaryFixture(slug: slug, myRole: role);

void main() {
  group('Message', () {
    test('a signed-in stranger may message a person who takes messages', () {
      final actions = sponsorPersonActions(
        person: _person,
        slug: 'nordwing',
        viewerId: 7,
        myBrands: const [],
      );

      expect(actions.message, PersonMessageAction.open);
    });

    test('a guest is asked to sign in first', () {
      // The conversation call would only 401; the sign-in page brings them
      // back here afterwards.
      final actions = sponsorPersonActions(
        person: _person,
        slug: 'nordwing',
        viewerId: null,
        myBrands: const [],
      );

      expect(actions.message, PersonMessageAction.signIn);
    });

    test('a person who takes messages only from friends is not offered', () {
      // A stranger's attempt would be refused, and the friend it would admit
      // has the profile's own button.
      for (final viewerId in [null, 7]) {
        final actions = sponsorPersonActions(
          person: _person.copyWith(acceptsMessages: false),
          slug: 'nordwing',
          viewerId: viewerId,
          myBrands: const [],
        );

        expect(actions.message, PersonMessageAction.hidden);
      }
    });

    test('nobody is offered a conversation with themselves', () {
      final actions = sponsorPersonActions(
        person: _person,
        slug: 'nordwing',
        viewerId: 152,
        myBrands: const [],
      );

      expect(actions.message, PersonMessageAction.hidden);
    });

    test('a person from a server that sends no id cannot be messaged', () {
      final actions = sponsorPersonActions(
        person: _person.copyWith(userId: null),
        slug: 'nordwing',
        viewerId: 7,
        myBrands: const [],
      );

      expect(actions.message, PersonMessageAction.hidden);
    });
  });

  group('Create tournament', () {
    test('an owner or a finance member of this brand may launch one', () {
      for (final role in [SponsorRole.owner, SponsorRole.finance]) {
        final actions = sponsorPersonActions(
          person: _person,
          slug: 'nordwing',
          viewerId: 7,
          myBrands: [_membership(role)],
        );

        expect(actions.canCreateTournament, isTrue, reason: role.name);
      }
    });

    test('a member who cannot spend is not offered one', () {
      // Attaching the brand to an event spends its money, which only an owner
      // or a finance member may do; the server refuses everybody else.
      for (final role in [
        SponsorRole.manager,
        SponsorRole.analyst,
        SponsorRole.unknown,
      ]) {
        final actions = sponsorPersonActions(
          person: _person,
          slug: 'nordwing',
          viewerId: 7,
          myBrands: [_membership(role)],
        );

        expect(actions.canCreateTournament, isFalse, reason: role.name);
      }
    });

    test('owning a different brand does not count', () {
      final actions = sponsorPersonActions(
        person: _person,
        slug: 'nordwing',
        viewerId: 7,
        myBrands: [_membership(.owner, slug: 'skyline-air')],
      );

      expect(actions.canCreateTournament, isFalse);
    });

    test('a visitor with no brands is not offered one', () {
      for (final viewerId in [null, 7]) {
        final actions = sponsorPersonActions(
          person: _person,
          slug: 'nordwing',
          viewerId: viewerId,
          myBrands: const [],
        );

        expect(actions.canCreateTournament, isFalse);
      }
    });
  });
}
