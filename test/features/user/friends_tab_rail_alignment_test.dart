import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/user/application/friends_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/friend.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/friend_repository.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/friends_tab.dart';

import 'profile_fixtures.dart';

const int _ownerId = 7;

/// Only the two reads the tab makes, stubbed at the repository boundary so the
/// real use cases and the real providers still run.
class _FakeFriendRepository implements FriendRepository {
  _FakeFriendRepository({this._friends = const [], this._requests = const []});

  final List<Friend> _friends;
  final List<FriendRequest> _requests;

  @override
  Future<List<Friend>> getFriends({required int userId}) async => _friends;

  @override
  Future<List<FriendRequest>> getRequests() async => _requests;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnsupportedError(
    '${invocation.memberName} is not part of this test',
  );
}

Friend _friend({required bool isMutual}) => Friend(
  id: 55,
  nickname: 'alice',
  rating: 1600,
  avatarUrl: null,
  presence: .online,
  isMutual: isMutual,
  title: null,
  challengePolicy: .nobody,
);

FriendRequest _request() => FriendRequest(
  userId: 81,
  nickname: 'carol',
  rating: 1480,
  avatarUrl: null,
  createdAt: DateTime(2026, 10, 30, 12),
);

/// Wide enough for the two-column branch — `Breakpoints.laptop` is 980/1.2
/// logical pixels, and the tab stacks below it.
Future<void> _pump(
  WidgetTester tester, {
  required bool isOwn,
  List<Friend> friends = const [],
  List<FriendRequest> requests = const [],
}) async {
  tester.view.physicalSize = const Size(1100, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        friendRepositoryProvider.overrideWith(
          (ref) => _FakeFriendRepository(friends: friends, requests: requests),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: FriendsTab(
                user: profileUserFixture(),
                userId: _ownerId,
                isOwn: isOwn,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

/// The top edge of the card carrying [title], in the same scaled window pixels
/// for every card on the page — only the difference between two of them is
/// asserted, never one against a constant.
double _cardTop(WidgetTester tester, String title) => tester
    .getTopLeft(
      find.ancestor(of: find.text(title), matching: find.byType(PfCard)),
    )
    .dy;

void main() {
  const yourFriends = 'Your friends';
  const theirFriends = "winged004's friends";
  const howFriendsWork = 'How friends work';
  const requests = 'Friend requests';

  /// The optional cards at the top of each column — incoming requests on your
  /// own profile, mutual friends on somebody else's — collapse to
  /// `SizedBox.shrink()` when they have nothing to say, but the 18px spacer
  /// that followed them in the column did not, so the column they head started
  /// 18px below the other one and the two columns' first visible cards never
  /// lined up.
  testWidgets(
    'with no incoming requests, your friends list must start level with the rail',
    (tester) async {
      await _pump(tester, isOwn: true);

      expect(_cardTop(tester, yourFriends), _cardTop(tester, howFriendsWork));
    },
  );

  testWidgets(
    'on a profile with no mutual friends, the rail must start level with the list',
    (tester) async {
      await _pump(tester, isOwn: false, friends: [_friend(isMutual: false)]);

      expect(_cardTop(tester, theirFriends), _cardTop(tester, howFriendsWork));
    },
  );

  /// And the gap is not simply gone: a card that *is* there still stands 18px
  /// clear of the one below it.
  testWidgets('an incoming request heads the column, 18px above the list', (
    tester,
  ) async {
    await _pump(tester, isOwn: true, requests: [_request()]);

    final requestsCard = find.ancestor(
      of: find.text(requests),
      matching: find.byType(PfCard),
    );

    expect(
      tester.getTopLeft(requestsCard).dy,
      _cardTop(tester, howFriendsWork),
    );
    expect(
      _cardTop(tester, yourFriends) - tester.getBottomLeft(requestsCard).dy,
      18,
    );
  });
}
