import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/application/session_providers.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/data/datasources/tournament_topics.dart';
import 'package:playchess2earn/src/features/tournaments/domain/arena_reaction.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournament_reactions_repository.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/send_arena_reaction_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/arena_reactions.dart';

/// Somebody watching an arena could do nothing short of typing in the chat.
/// A reaction is one tap, and everyone on the page sees it rise over the board.
void main() {
  const id = 'tourney000001';

  test('the reactions topic sits under the arena topic a guest may follow', () {
    expect(
      TournamentTopics.reactions('abc123'),
      '/topic/tournament/abc123/reactions',
    );
    expect(TournamentTopics.reactions('abc123'), isNot(contains(r'$')));
  });

  test('a reaction is read off the wire by name, and an unknown one is not '
      'a reaction', () {
    expect(ArenaReaction.tryParse('FIRE'), ArenaReaction.fire);
    expect(ArenaReaction.tryParse('GG'), ArenaReaction.gg);
    expect(ArenaReaction.tryParse('CONFETTI'), isNull);
    expect(ArenaReaction.tryParse(null), isNull);
    expect(ArenaReaction.clap.wire, 'CLAP');
  });

  testWidgets('a tap sends the reaction for a signed-in viewer', (
    tester,
  ) async {
    final repository = _Repository();

    await _pump(tester, id: id, token: 'token', repository: repository);

    await tester.tap(find.byTooltip('Applause'));
    await tester.pump();

    expect(repository.sent, [(id, ArenaReaction.clap)]);
  });

  testWidgets('a guest is asked to sign in instead', (tester) async {
    final repository = _Repository();
    var asked = 0;

    await _pump(
      tester,
      id: id,
      token: null,
      repository: repository,
      onSignIn: () => asked++,
    );

    await tester.tap(find.byTooltip('Fire'));
    await tester.pump();

    expect(repository.sent, isEmpty);
    expect(asked, 1);
  });

  testWidgets('a reaction that arrives rises over the board and is gone', (
    tester,
  ) async {
    final arrivals = StreamController<ArenaReaction>();

    addTearDown(arrivals.close);

    await _pump(tester, id: id, token: null, arrivals: arrivals.stream);

    expect(find.byKey(ArenaReactionRain.riserKey), findsNothing);

    arrivals.add(ArenaReaction.fire);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byKey(ArenaReactionRain.riserKey), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pump();

    expect(find.byKey(ArenaReactionRain.riserKey), findsNothing);
  });

  testWidgets('the same reaction from two people is two in the air', (
    tester,
  ) async {
    final arrivals = StreamController<ArenaReaction>();

    addTearDown(arrivals.close);

    await _pump(tester, id: id, token: null, arrivals: arrivals.stream);

    arrivals.add(ArenaReaction.fire);
    await tester.pump();
    arrivals.add(ArenaReaction.fire);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byKey(ArenaReactionRain.riserKey), findsNWidgets(2));

    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
  });
}

Future<void> _pump(
  WidgetTester tester, {
  required String id,
  required String? token,
  _Repository? repository,
  Stream<ArenaReaction>? arrivals,
  VoidCallback? onSignIn,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        sessionAccessTokenProvider.overrideWithValue(token),
        sendArenaReactionUseCaseProvider.overrideWithValue(
          SendArenaReactionUseCase(repository: repository ?? _Repository()),
        ),
        arenaReactionsProvider(id).overrideWith(
          (ref) =>
              arrivals?.map(ArenaReactionArrival.new) ?? const Stream.empty(),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: Column(
              children: [
                SizedBox(
                  width: 360,
                  height: 360,
                  child: Stack(
                    children: [
                      const Positioned.fill(
                        child: ColoredBox(color: Colors.black),
                      ),
                      Positioned.fill(
                        child: ArenaReactionRain(tournamentId: id),
                      ),
                    ],
                  ),
                ),
                ArenaReactionBar(tournamentId: id, onSignIn: onSignIn ?? () {}),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
}

class _Repository implements TournamentReactionsRepository {
  final List<(String, ArenaReaction)> sent = [];

  @override
  Future<void> send({
    required String tournamentId,
    required ArenaReaction reaction,
  }) async => sent.add((tournamentId, reaction));
}
