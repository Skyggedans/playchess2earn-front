import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/user/application/friends_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/friend.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/friend_repository.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/profile_header.dart';

import 'profile_fixtures.dart';

const int _userId = 7;

/// A friend repository whose mutations answer only when the test says so.
///
/// The mutations used to be fired without `await` and without `catch`, so a
/// refusal was indistinguishable from a success and a second tap during the
/// first request sent a second request. Both need a call that is still in
/// flight to be observable, which a plain throwing double cannot give.
class _FakeFriendRepository implements FriendRepository {
  _FakeFriendRepository({this.isRefusing = false});

  final bool isRefusing;
  final List<String> calls = [];

  Completer<void>? _pending;

  /// Lets the outstanding mutation finish successfully.
  void release() {
    _pending?.complete();
    _pending = null;
  }

  Future<void> _mutate(String name) {
    calls.add(name);

    if (isRefusing) return Future.error(Exception('refused'));

    final completer = Completer<void>();
    _pending = completer;

    return completer.future;
  }

  @override
  Future<void> accept({required int userId}) => _mutate('accept');

  @override
  Future<void> cancelRequest({required int userId}) => _mutate('cancelRequest');

  @override
  Future<void> decline({required int userId}) => _mutate('decline');

  @override
  Future<void> remove({required int userId}) => _mutate('remove');

  @override
  Future<void> sendRequest({required int userId}) => _mutate('sendRequest');

  @override
  Future<List<Friend>> getFriends({required int userId}) async => const [];

  @override
  Future<List<FriendRequest>> getRequests() async => const [];

  @override
  Future<FriendshipRelation> status({required int userId}) async =>
      FriendshipRelation.none;
}

Future<_FakeFriendRepository> _pump(
  WidgetTester tester, {
  required FriendshipRelation relation,
  bool isRefusing = false,
}) async {
  final repository = _FakeFriendRepository(isRefusing: isRefusing);

  await tester.binding.setSurfaceSize(const Size(1400, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      // Riverpod retries a failed provider, which would flip the relation back
      // to loading before the branch under test ever renders.
      retry: (retryCount, error) => null,
      overrides: [
        friendRepositoryProvider.overrideWithValue(repository),
        friendshipStatusProvider(_userId).overrideWith((ref) async => relation),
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

  await tester.pump();

  return repository;
}

void main() {
  testWidgets('a refused friend request says so instead of looking sent', (
    tester,
  ) async {
    final repository = await _pump(
      tester,
      relation: FriendshipRelation.none,
      isRefusing: true,
    );

    await tester.tap(find.text('+ Add friend'));
    await tester.pump();
    await tester.pump();

    expect(repository.calls, ['sendRequest']);
    expect(find.text("Couldn't do that — please try again"), findsOneWidget);
  });

  testWidgets('a second tap while the first is in flight sends nothing', (
    tester,
  ) async {
    final repository = await _pump(tester, relation: FriendshipRelation.none);

    await tester.tap(find.text('+ Add friend'));
    await tester.pump();

    await tester.tap(find.text('+ Add friend'));
    await tester.pump();

    expect(repository.calls, ['sendRequest']);

    repository.release();
    await tester.pumpAndSettle();
  });

  testWidgets('a request you sent can be taken back', (tester) async {
    final repository = await _pump(
      tester,
      relation: FriendshipRelation.outgoingPending,
    );

    // The button was drawn and inert: `onTap` handled `none` and
    // `incomingPending` only, so "Request sent" was a dead end.
    await tester.tap(find.text('Request sent'));
    await tester.pump();

    expect(repository.calls, ['cancelRequest']);

    repository.release();
    await tester.pumpAndSettle();
  });
}
