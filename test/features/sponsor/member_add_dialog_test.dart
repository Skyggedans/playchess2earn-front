import 'package:dio/dio.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart' hide Page;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/domain/entities/page.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/entities/player.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_filter.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_top_earners.dart';
import 'package:playchess2earn/src/features/players/domain/enums/player_category.dart';
import 'package:playchess2earn/src/features/players/domain/enums/players_sort.dart';
import 'package:playchess2earn/src/features/players/domain/repositories/players_repository.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/dialogs/member_add_dialog.dart';

import '../players/players_fixtures.dart';
import 'sponsor_fakes.dart';

class _Players implements PlayersRepository {
  final List<String?> searches = [];

  @override
  Future<Players> getPlayers({
    required int pageNumber,
    required int pageSize,
    PlayersSorting? sorting,
    PlayerFilter? filter,
    PlayerCategory? category,
  }) async {
    searches.add(filter?.search);

    final found = filter?.search == 'zz'
        ? <Player>[]
        : [
            player(id: 5, nickname: 'anna.berg'),
            player(id: 6, nickname: 'anders'),
          ];

    return Players(
      page: Page<Player, PlayersSort>(
        content: IList(found),
        number: 0,
        totalPages: 1,
        totalElements: found.length,
      ),
    );
  }

  @override
  Future<PlayersStats> getStats() => throw UnimplementedError();

  @override
  Future<PlayersTopEarners> getTopEarners() => throw UnimplementedError();
}

Future<void> _open(
  WidgetTester tester,
  FakeSponsorRepository repository,
  _Players players,
) async {
  tester.view.physicalSize = const Size(1000, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sponsorRepositoryProvider.overrideWith((ref) => repository),
        playersRepositoryProvider.overrideWith((ref) => players),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showMemberAddDialog(context, slug: 'nordwing'),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(E2eKeys.brandMemberAddNickname), text);
  // A frame first, so the debounce timer starts before the clock moves.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the dialog is headed and its controls are keyed', (
    tester,
  ) async {
    await _open(tester, FakeSponsorRepository(), _Players());

    expect(find.text('Add a team member'), findsOneWidget);
    expect(find.text('Start typing a player\'s nickname'), findsOneWidget);
    expect(find.byKey(E2eKeys.brandMemberAddNickname), findsOneWidget);
    expect(find.byKey(E2eKeys.brandMemberAddRole), findsOneWidget);
    expect(find.byKey(E2eKeys.brandMemberAddSubmit), findsOneWidget);
  });

  testWidgets('one character asks nobody', (tester) async {
    final players = _Players();

    await _open(tester, FakeSponsorRepository(), players);
    await _type(tester, 'a');

    expect(players.searches, isEmpty);
    expect(
      find.byKey(E2eKeys.brandMemberSuggestion('anna.berg')),
      findsNothing,
    );
  });

  testWidgets('two characters offer players, keyed by nickname', (
    tester,
  ) async {
    final players = _Players();

    await _open(tester, FakeSponsorRepository(), players);
    await _type(tester, 'an');

    expect(players.searches, ['an']);
    expect(
      find.byKey(E2eKeys.brandMemberSuggestion('anna.berg')),
      findsOneWidget,
    );
    expect(find.byKey(E2eKeys.brandMemberSuggestion('anders')), findsOneWidget);
  });

  testWidgets('a leading at-sign is not part of the nickname searched for', (
    tester,
  ) async {
    // The field invites one — people type `@anna` — and `submit` already
    // strips it, so the search asking for "@anna" and the add asking for
    // "anna" were two different questions and the suggestions came back empty.
    final players = _Players();

    await _open(tester, FakeSponsorRepository(), players);
    await _type(tester, '@an');

    expect(players.searches, ['an']);
    expect(
      find.byKey(E2eKeys.brandMemberSuggestion('anna.berg')),
      findsOneWidget,
    );
  });

  testWidgets('typing fast asks once, for what was typed last', (tester) async {
    final players = _Players();

    await _open(tester, FakeSponsorRepository(), players);

    await tester.enterText(find.byKey(E2eKeys.brandMemberAddNickname), 'an');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byKey(E2eKeys.brandMemberAddNickname), 'ann');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(players.searches, ['ann']);
  });

  testWidgets('nobody found says so', (tester) async {
    await _open(tester, FakeSponsorRepository(), _Players());
    await _type(tester, 'zz');

    expect(find.text('No player with that nickname'), findsOneWidget);
  });

  testWidgets('a picked suggestion, a role and Add send that nickname', (
    tester,
  ) async {
    final repository = FakeSponsorRepository();

    await _open(tester, repository, _Players());
    await _type(tester, 'an');
    await tester.tap(find.byKey(E2eKeys.brandMemberSuggestion('anna.berg')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(E2eKeys.brandMemberAddRole));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finance').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(E2eKeys.brandMemberAddSubmit));
    await tester.pumpAndSettle();

    expect(repository.teamCalls, ['add:anna.berg:finance']);
    expect(find.text('Add a team member'), findsNothing);
  });

  testWidgets('the server\'s sentence is shown inside the dialog', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..failTeamNext = DioException(
        requestOptions: RequestOptions(),
        response: Response(
          requestOptions: RequestOptions(),
          statusCode: 404,
          data: {'message': 'No player with the nickname nobody.'},
        ),
      );

    await _open(tester, repository, _Players());
    await _type(tester, 'nobody');
    await tester.tap(find.byKey(E2eKeys.brandMemberAddSubmit));
    await tester.pumpAndSettle();

    expect(find.text('No player with the nickname nobody.'), findsOneWidget);
    expect(find.text('Add a team member'), findsOneWidget);
  });

  testWidgets('Cancel closes the dialog and adds nobody', (tester) async {
    final repository = FakeSponsorRepository();

    await _open(tester, repository, _Players());
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Add a team member'), findsNothing);
    expect(repository.teamCalls, isEmpty);
  });
}
