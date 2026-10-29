import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/create_game/presentation/dialogs/challenge_dialog.dart';
import 'package:playchess2earn/src/features/messages/application/messages_provider.dart';
import 'package:playchess2earn/src/features/messages/domain/entities/conversation.dart';
import 'package:playchess2earn/src/features/messages/domain/repositories/messages_repository.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/application/friends_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/friend.dart';
import 'package:playchess2earn/src/features/user/domain/enums/challenge_policy.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/friend_repository.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/friends_tab.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';

import 'profile_fixtures.dart';

const _viewer = User(id: 7, email: 'bob@test', nickname: 'bob');
const _ownerId = 7;
const _friendId = 55;

Friend _friendFixture({
  String? title,
  ChallengePolicy challengePolicy = .everyone,
  bool isMutual = true,
}) => Friend(
  id: _friendId,
  nickname: 'alice',
  rating: 1600,
  avatarUrl: null,
  presence: .online,
  isMutual: isMutual,
  title: title,
  challengePolicy: challengePolicy,
);

/// Only the reads, stubbed at the repository boundary so the real use cases
/// and the real providers still run.
class _FakeFriendRepository implements FriendRepository {
  _FakeFriendRepository({Friend? friend})
    : _friend = friend ?? _friendFixture();

  final Friend _friend;

  @override
  Future<List<Friend>> getFriends({required int userId}) async => [_friend];

  @override
  Future<List<FriendRequest>> getRequests() async => const [];

  @override
  Future<FriendshipRelation> status({required int userId}) async => .friends;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnsupportedError(
    '${invocation.memberName} is not part of this test',
  );
}

/// The thread with whoever is asked for, recording who that was.
class _FakeMessagesRepository implements MessagesRepository {
  final openedFor = <int>[];

  @override
  Future<Conversation> openConversation({required int userId}) async {
    openedFor.add(userId);

    return Conversation(
      id: 912,
      otherUser: User(id: userId, email: 'alice@test', nickname: 'alice'),
      roomKey: 'room-$userId',
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnsupportedError(
    '${invocation.memberName} is not part of this test',
  );
}

Future<void> _pump(
  WidgetTester tester, {
  bool isOwn = true,
  double width = 1100,
  Friend? friend,
  _FakeMessagesRepository? messages,
  List<String>? visited,
}) async {
  tester.view.physicalSize = Size(width, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(
          body: SingleChildScrollView(
            child: FriendsTab(
              user: profileUserFixture(),
              userId: _ownerId,
              isOwn: isOwn,
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/messages/:id',
        builder: (context, state) {
          visited?.add(state.uri.path);

          return const Scaffold(body: Text('thread'));
        },
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) => Future.value(_viewer)),
        friendRepositoryProvider.overrideWith(
          (ref) => _FakeFriendRepository(friend: friend),
        ),
        messagesRepositoryProvider.overrideWith(
          (ref) => messages ?? _FakeMessagesRepository(),
        ),
        walletBalanceProvider.overrideWith(
          (ref) => Future.value(
            const WalletBalance(
              availableUsd: 50,
              pendingUsd: 0,
              currency: 'USD',
            ),
          ),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          routerConfig: router,
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  final challenge = find.byKey(E2eKeys.friendRowChallenge('alice'));
  final message = find.byKey(E2eKeys.friendRowMessage('alice'));

  /// The row ended at "View" while both of these already existed and worked
  /// in the profile header, taking exactly what the row already holds.
  testWidgets('a friend\'s row must offer Challenge and Message', (
    tester,
  ) async {
    await _pump(tester);

    expect(challenge, findsOneWidget);
    expect(message, findsOneWidget);
  });

  testWidgets('a visitor sees them too, and no remove button', (tester) async {
    await _pump(tester, isOwn: false);

    expect(challenge, findsOneWidget);
    expect(message, findsOneWidget);
    expect(find.byIcon(Icons.close_rounded), findsNothing);
  });

  testWidgets('Challenge must open the dialog aimed at that friend', (
    tester,
  ) async {
    await _pump(tester);

    await tester.tap(challenge);
    await tester.pumpAndSettle();

    expect(find.byType(ChallengeDialog), findsOneWidget);
    expect(
      tester.widget<ChallengeDialog>(find.byType(ChallengeDialog)).nickname,
      'alice',
    );
  });

  testWidgets('Message must open the thread with that friend', (tester) async {
    final messages = _FakeMessagesRepository();
    final visited = <String>[];

    await _pump(tester, messages: messages, visited: visited);

    await tester.tap(message);
    await tester.pumpAndSettle();

    expect(messages.openedFor, [_friendId]);
    expect(visited, ['/messages/912']);
  });

  /// Four controls do not fit a narrow row, and "it rendered without throwing"
  /// is not "it fits" — under flutter test an overflow fails the test, so this
  /// is the assertion that keeps the stacked branch honest.
  testWidgets('a narrow row still offers both and does not overflow', (
    tester,
  ) async {
    await _pump(tester, width: 420);

    expect(challenge, findsOneWidget);
    expect(message, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  /// The title was stored on the user all along and simply never sent, so the
  /// row the mockup draws with a gold pill beside the nickname had none.
  testWidgets('a friend\'s title must be shown beside their nickname', (
    tester,
  ) async {
    await _pump(tester, friend: _friendFixture(title: 'GM'));

    expect(find.text('GM'), findsOneWidget);
  });

  testWidgets('a friend who takes no challenges must not be offered one', (
    tester,
  ) async {
    await _pump(tester, friend: _friendFixture(challengePolicy: .nobody));

    expect(challenge, findsNothing);
    expect(message, findsOneWidget);
  });

  testWidgets('a friend who takes them from friends is offered one here', (
    tester,
  ) async {
    await _pump(tester, friend: _friendFixture(challengePolicy: .friends));

    expect(challenge, findsOneWidget);
  });

  /// Somebody else's friends list: these are their friends, not the viewer's,
  /// and only `isMutual` says otherwise.
  ///
  /// Two tests rather than two pumps: a second `pumpWidget` into one
  /// `ProviderScope` keeps the first scope's overrides, so the second half
  /// would silently re-assert the first.
  testWidgets('a visitor is not offered a friend-only challenge', (
    tester,
  ) async {
    await _pump(
      tester,
      isOwn: false,
      friend: _friendFixture(challengePolicy: .friends, isMutual: false),
    );

    expect(challenge, findsNothing);
  });

  testWidgets('a visitor who is also their friend is offered it', (
    tester,
  ) async {
    await _pump(
      tester,
      isOwn: false,
      friend: _friendFixture(challengePolicy: .friends),
    );

    expect(challenge, findsOneWidget);
  });
}
