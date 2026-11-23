import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/players_cells.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import 'players_fixtures.dart';

const _me = User(id: 7, nickname: 'alice');

/// The viewer's outgoing list on a server that can withdraw one.
class _Repository implements LobbyRepository {
  _Repository(this.outgoing);

  List<Game> outgoing;

  final cancelled = <String>[];

  @override
  Future<List<Game>> getOutgoingChallenges() async => List.of(outgoing);

  @override
  Future<void> cancelGame(String id) async {
    cancelled.add(id);
    outgoing = outgoing.where((game) => game.id != id).toList();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

Game _challengeTo(String nickname) => Game.defaults().copyWith(
  id: 'c-$nickname',
  type: .challenge,
  creatorNickname: _me.nickname,
  nicknameToChallenge: nickname,
);

Future<void> _pump(WidgetTester tester, _Repository repository) async {
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: [
        currentUserProvider.overrideWith((ref) async => _me),
        lobbyRepositoryProvider.overrideWith((ref) => repository),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: Column(
              children: [
                PlayerActions(
                  player: player(id: 9, nickname: 'bob'),
                  showFollow: false,
                ),
                PlayerActions(
                  player: player(id: 10, nickname: 'carol'),
                  showFollow: false,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 100));
}

/// EG-800: a challenge used to disappear for its sender the moment it went,
/// and the board kept offering Challenge to the same player — whose second
/// challenge the server could only refuse.
void main() {
  final board = t.players.board;

  testWidgets('a player already challenged reads Sent instead of Challenge', (
    tester,
  ) async {
    await _pump(tester, _Repository([_challengeTo('bob')]));

    expect(find.text(board.sent), findsOneWidget);
    expect(find.byTooltip(board.cancelChallenge), findsOneWidget);
    expect(
      find.text(board.challenge),
      findsOneWidget,
      reason: 'carol, who has not been challenged, keeps her button',
    );
  });

  testWidgets('Cancel withdraws the challenge and Challenge comes back', (
    tester,
  ) async {
    final repository = _Repository([_challengeTo('bob')]);

    await _pump(tester, repository);

    await tester.tap(find.byTooltip(board.cancelChallenge));
    await tester.pump(const Duration(milliseconds: 100));

    expect(repository.cancelled, ['c-bob']);
    expect(find.text(board.sent), findsNothing);
    expect(find.text(board.challenge), findsNWidgets(2));
  });
}
