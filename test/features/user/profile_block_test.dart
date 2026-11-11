import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/application/block_provider.dart';
import 'package:playchess2earn/src/features/user/application/friends_provider.dart';
import 'package:playchess2earn/src/features/user/application/profile_games_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/block.dart';
import 'package:playchess2earn/src/features/user/domain/entities/friend.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/block_repository.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/profile_header.dart';

import 'profile_fixtures.dart';

const int _userId = 7;
const _viewer = User(id: 1, email: 'me@test', nickname: 'me');

final _t = AppLocale.en.buildSync().user.profile;

/// The block list as the server keeps it: a block adds, an unblock removes,
/// and the list read afterwards says so.
class _FakeBlockRepository implements BlockRepository {
  _FakeBlockRepository({bool isBlocked = false})
    : _blocked = {if (isBlocked) _userId};

  final Set<int> _blocked;
  final calls = <String>[];

  @override
  Future<List<BlockedUser>> blocked() async => [
    for (final id in _blocked)
      BlockedUser(id: id, nickname: 'susanin', rating: 1500),
  ];

  @override
  Future<void> block({required int userId}) async {
    calls.add('block $userId');
    _blocked.add(userId);
  }

  @override
  Future<void> unblock({required int userId}) async {
    calls.add('unblock $userId');
    _blocked.remove(userId);
  }
}

Future<_FakeBlockRepository> _pump(
  WidgetTester tester, {
  bool isBlocked = false,
}) async {
  final repository = _FakeBlockRepository(isBlocked: isBlocked);

  await tester.binding.setSurfaceSize(const Size(1400, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      retry: (retryCount, error) => null,
      overrides: [
        currentUserProvider.overrideWith((ref) async => _viewer),
        blockRepositoryProvider.overrideWithValue(repository),
        friendshipStatusProvider(
          _userId,
        ).overrideWith((ref) async => FriendshipRelation.none),
        profileGamesProvider(_viewer.id!).overrideWith((ref) async => const []),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: ProfileHeader(
                user: profileUserFixture(name: 'susanin'),
                userId: _userId,
                isOwn: false,
                onReputationTap: () {},
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();

  return repository;
}

Future<void> _openMenu(WidgetTester tester) async {
  await tester.tap(find.byType(PopupMenuButton<String>));
  await tester.pumpAndSettle();
}

/// EG-734: a profile offered Challenge, Add friend and Follow, and nothing for
/// a player the viewer wants nothing to do with.
void main() {
  testWidgets('the menu blocks a player only after asking', (tester) async {
    final repository = await _pump(tester);

    await _openMenu(tester);
    await tester.tap(find.text(_t.actions.block));
    await tester.pumpAndSettle();

    // Asked first, with what a block does and does not do.
    expect(find.text(_t.block.title(nickname: 'susanin')), findsOneWidget);
    expect(repository.calls, isEmpty);

    await tester.tap(find.text(_t.block.confirm));
    await tester.pumpAndSettle();

    expect(repository.calls, ['block $_userId']);
  });

  testWidgets('backing out of the question blocks nobody', (tester) async {
    final repository = await _pump(tester);

    await _openMenu(tester);
    await tester.tap(find.text(_t.actions.block));
    await tester.pumpAndSettle();
    await tester.tap(find.text(_t.actions.cancel));
    await tester.pumpAndSettle();

    expect(repository.calls, isEmpty);
  });

  testWidgets('a blocked player\'s profile says so and offers no way to reach '
      'them, only the way back', (tester) async {
    final repository = await _pump(tester, isBlocked: true);

    expect(find.text(_t.actions.blocked), findsOneWidget);
    expect(find.text(_t.actions.challenge), findsNothing);
    expect(find.text(_t.actions.addFriend), findsNothing);

    await _openMenu(tester);

    expect(find.text(_t.actions.block), findsNothing);

    await tester.tap(find.text(_t.actions.unblock));
    await tester.pumpAndSettle();

    expect(repository.calls, ['unblock $_userId']);
    expect(find.text(_t.actions.addFriend), findsOneWidget);
  });

  testWidgets('a report with no game between the two says what it needs', (
    tester,
  ) async {
    await _pump(tester);

    await _openMenu(tester);
    await tester.tap(find.text(_t.actions.report));
    await tester.pumpAndSettle();

    expect(find.text(_t.report.title(nickname: 'susanin')), findsOneWidget);
    expect(find.text(_t.report.noGames(nickname: 'susanin')), findsOneWidget);
    expect(find.text(_t.report.send), findsNothing);
  });
}
