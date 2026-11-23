import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';
import 'package:playchess2earn/src/features/lobby/integration/challenges.dart';
import 'package:playchess2earn/src/features/lobby/integration/lobby_adapter.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/outgoing_challenges.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

const _me = User(id: 7, nickname: 'alice');

/// Sent at 12:00; the tests read it at 12:03 or later.
Game _challenge(String id, String to, {num stake = 10}) =>
    Game.defaults().copyWith(
      id: id,
      type: .challenge,
      creatorNickname: _me.nickname,
      nicknameToChallenge: to,
      bet: Money.fromNum(stake, isoCode: 'USDT'),
      timeLimit: .limited,
      time: const Duration(minutes: 3),
      timeIncrement: const Duration(seconds: 2),
      createdAt: DateTime.now().subtract(const Duration(minutes: 3)),
    );

/// The sender's outgoing list on a server that can withdraw one.
class _Repository implements LobbyRepository {
  _Repository(this.outgoing);

  List<Game> outgoing;

  int reads = 0;

  final cancelled = <String>[];

  /// When set, every cancel is refused, as for a challenge answered meanwhile.
  bool isCancelRefused = false;

  @override
  Future<List<Game>> getOutgoingChallenges() async {
    reads++;

    return List.of(outgoing);
  }

  @override
  Future<void> cancelGame(String id) async {
    if (isCancelRefused) throw Exception('answered');

    cancelled.add(id);
    outgoing = outgoing.where((game) => game.id != id).toList();
  }

  @override
  Future<Game> createGame(Game game, {bool? screenCapable}) async =>
      game.copyWith(id: 'new');

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

ProviderContainer _container(_Repository repository, {User? user = _me}) {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      currentUserProvider.overrideWith((ref) async => user),
      lobbyRepositoryProvider.overrideWith((ref) => repository),
    ],
  );

  addTearDown(container.dispose);

  return container;
}

/// A provider that hands its [Ref] to the test, which the lobby adapter needs.
final _refProvider = Provider<Ref>((ref) => ref);

Future<void> _pump(WidgetTester tester, _Repository repository) async {
  tester.view.physicalSize = const Size(900, 800);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: [
        authorizedDioProvider.overrideWith((ref) => Dio()),
        currentUserProvider.overrideWith((ref) async => _me),
        lobbyRepositoryProvider.overrideWith((ref) => repository),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: OutgoingChallenges()),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  final outgoing = t.lobby.outgoing;

  group('the outgoing list', () {
    test(
      'is the sender\'s own waiting challenges, as the server lists them',
      () async {
        final repository = _Repository([
          _challenge('c2', 'carol'),
          _challenge('c1', 'bob'),
        ]);

        final container = _container(repository);

        container.listen(outgoingChallengesControllerProvider, (_, _) {});

        final challenges = await container.read(
          outgoingChallengesControllerProvider.future,
        );

        expect(challenges.map((game) => game.id), ['c2', 'c1']);
        expect(
          container.read(outgoingChallengeToProvider('bob'))?.id,
          'c1',
          reason: 'the players board finds a pending challenge by nickname',
        );
        expect(container.read(outgoingChallengeToProvider('dave')), isNull);
      },
    );

    test('is empty for a guest, who is never asked about', () async {
      final repository = _Repository([_challenge('c1', 'bob')]);
      final container = _container(repository, user: null);

      container.listen(outgoingChallengesControllerProvider, (_, _) {});

      expect(
        await container.read(outgoingChallengesControllerProvider.future),
        isEmpty,
      );
      expect(repository.reads, 0);
    });

    test('loses a challenge the moment it is cancelled', () async {
      final repository = _Repository([_challenge('c1', 'bob')]);
      final container = _container(repository);

      container.listen(outgoingChallengesControllerProvider, (_, _) {});

      final challenge = (await container.read(
        outgoingChallengesControllerProvider.future,
      )).single;

      await container
          .read(outgoingChallengesControllerProvider.notifier)
          .cancel(challenge);

      expect(repository.cancelled, ['c1']);
      expect(
        container.read(outgoingChallengesControllerProvider).value,
        isEmpty,
      );
    });

    test('is read again once a challenge is sent', () async {
      final repository = _Repository(const []);
      final container = _container(repository);

      container.listen(outgoingChallengesControllerProvider, (_, _) {});
      await container.read(outgoingChallengesControllerProvider.future);

      expect(repository.reads, 1);

      repository.outgoing = [_challenge('c1', 'bob')];

      await createLobbyGame(
        container.read(_refProvider),
        _challenge('draft', 'bob'),
      );

      final challenges = await container.read(
        outgoingChallengesControllerProvider.future,
      );

      expect(repository.reads, 2);
      expect(challenges.single.id, 'c1');
    });

    test('is read again when the notifications feature asks', () async {
      final repository = _Repository(const []);
      final container = _container(repository);

      container.listen(outgoingChallengesControllerProvider, (_, _) {});
      await container.read(outgoingChallengesControllerProvider.future);

      refreshOutgoingChallenges(container.read(_refProvider));
      await container.read(outgoingChallengesControllerProvider.future);

      expect(repository.reads, 2);
    });
  });

  group('Waiting for an answer', () {
    testWidgets('is not drawn while nothing waits', (tester) async {
      await _pump(tester, _Repository(const []));

      expect(find.text(outgoing.title), findsNothing);
      expect(
        tester.getSize(find.byType(OutgoingChallenges)).height,
        0,
        reason: 'an empty list takes no room in the lobby',
      );
    });

    testWidgets(
      'names the opponent, the mode, the stake and how long it has waited',
      (tester) async {
        await _pump(tester, _Repository([_challenge('c1', 'bob', stake: 25)]));

        expect(find.text(outgoing.title), findsOneWidget);
        expect(find.text(outgoing.to(nickname: 'bob')), findsOneWidget);
        expect(find.textContaining('3+2'), findsOneWidget);
        expect(find.textContaining('25'), findsOneWidget);
        expect(
          find.textContaining(outgoing.waiting(wait: '3m 00s')),
          findsOneWidget,
        );
        expect(
          tester.getSize(find.text(outgoing.cancel)).height,
          greaterThan(0),
        );
      },
    );

    testWidgets('Cancel withdraws the challenge and the row goes', (
      tester,
    ) async {
      final repository = _Repository([
        _challenge('c1', 'bob'),
        _challenge('c2', 'carol'),
      ]);

      await _pump(tester, repository);

      await tester.tap(find.text(outgoing.cancel).first);
      await tester.pump(const Duration(milliseconds: 100));

      expect(repository.cancelled, ['c1']);
      expect(find.text(outgoing.to(nickname: 'bob')), findsNothing);
      expect(find.text(outgoing.to(nickname: 'carol')), findsOneWidget);
      expect(find.text(outgoing.cancelled(nickname: 'bob')), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('a refused cancel says so and keeps the row', (tester) async {
      final repository = _Repository([_challenge('c1', 'bob')])
        ..isCancelRefused = true;

      await _pump(tester, repository);

      await tester.tap(find.text(outgoing.cancel));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text(outgoing.cancelError), findsOneWidget);
      expect(find.text(outgoing.to(nickname: 'bob')), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
    });
  });
}
