import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/messages/integration/widgets.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_person_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_person_actions.dart';

const _person = SponsorPerson(
  userId: 152,
  nickname: 'm.lindqvist',
  name: 'Maja Lindqvist',
  role: .owner,
  acceptsMessages: true,
);

/// What the card was asked to do, in order.
final _taps = <String>[];

Future<void> _pump(
  WidgetTester tester, {
  SponsorPerson person = _person,
  PersonMessageAction message = .hidden,
  bool canCreateTournament = false,
}) async {
  _taps.clear();

  await tester.pumpWidget(
    ProviderScope(
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          home: Scaffold(
            body: SizedBox(
              width: 420,
              child: BrandPersonBlock(
                person: person,
                message: message,
                canCreateTournament: canCreateTournament,
                onOpenProfile: () => _taps.add('profile'),
                onSignInToMessage: () => _taps.add('sign in'),
                onCreateTournament: () => _taps.add('create'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  final t = AppLocale.en.buildSync().sponsor.person;

  testWidgets('the person is named beside their nickname', (tester) async {
    await _pump(tester);

    expect(find.text('Maja Lindqvist'), findsOneWidget);
    expect(find.text('@m.lindqvist'), findsOneWidget);
  });

  testWidgets('a person with no name given shows the nickname alone', (
    tester,
  ) async {
    await _pump(tester, person: _person.copyWith(name: null));

    expect(find.text('@m.lindqvist'), findsOneWidget);
    expect(find.text('Maja Lindqvist'), findsNothing);
  });

  testWidgets('the line under the name says what their role is', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text(t.roleOwner), findsOneWidget);

    await _pump(tester, person: _person.copyWith(role: .finance));

    expect(find.text(t.roleFinance), findsOneWidget);
    expect(find.text(t.roleOwner), findsNothing);
  });

  testWidgets('tapping the person opens their profile', (tester) async {
    await _pump(tester);
    await tester.tap(find.text('@m.lindqvist'));

    expect(_taps, ['profile']);
  });

  testWidgets('a viewer who may message gets the messages button', (
    tester,
  ) async {
    await _pump(tester, message: .open);

    final button = find.byKey(E2eKeys.sponsorPersonMessage);

    expect(button, findsOneWidget);
    expect(tester.widget<MessageButton>(button).userId, 152);
  });

  testWidgets('a guest\'s Message sends them to sign in', (tester) async {
    await _pump(tester, message: .signIn);

    expect(find.byType(MessageButton), findsNothing);

    await tester.tap(find.byKey(E2eKeys.sponsorPersonMessage));

    expect(_taps, ['sign in']);
  });

  testWidgets('no Message at all when it is not on offer', (tester) async {
    await _pump(tester);

    expect(find.byKey(E2eKeys.sponsorPersonMessage), findsNothing);
    expect(find.byType(MessageButton), findsNothing);
  });

  testWidgets('a member who can spend may create a tournament', (tester) async {
    await _pump(tester, canCreateTournament: true);
    await tester.tap(find.byKey(E2eKeys.sponsorPersonCreateTournament));

    expect(find.text(t.createTournament), findsOneWidget);
    expect(_taps, ['create']);
  });

  testWidgets('anybody else is not offered one', (tester) async {
    await _pump(tester, message: .open);

    expect(find.byKey(E2eKeys.sponsorPersonCreateTournament), findsNothing);
  });

  testWidgets('both actions fit a phone-width card', (tester) async {
    await _pump(tester, message: .open, canCreateTournament: true);

    expect(tester.takeException(), isNull);
  });
}
