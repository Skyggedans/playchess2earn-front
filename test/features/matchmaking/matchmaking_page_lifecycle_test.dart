import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/create_game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/matchmaking/application/providers.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/repositories/matchmaking_repository.dart';
import 'package:playchess2earn/src/features/matchmaking/presentation/pages/matchmaking_page.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

void main() {
  testWidgets('a search that answers after the page is gone does not throw', (
    tester,
  ) async {
    // The auto-start request routinely outlives the screen — the player leaves,
    // or a failure tears it down — and a hook's state is disposed with its
    // widget. Writing the busy flag afterwards threw
    // "A ValueNotifier<bool> was used after being disposed".
    final repository = _SlowRepository();

    await _pump(tester, repository);

    // The request is in flight; take the page away before it answers.
    await _unmount(tester);

    repository.complete();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('a search that fails after the page is gone does not throw', (
    tester,
  ) async {
    final repository = _SlowRepository();

    await _pump(tester, repository);
    await _unmount(tester);

    repository.fail();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}

Future<void> _pump(WidgetTester tester, _SlowRepository repository) async {
  tester.view.physicalSize = const Size(900, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => _user),
        matchmakingRepositoryProvider.overrideWithValue(repository),
        matchmakingUpdatesRepositoryProvider.overrideWithValue(repository),
        // An Off draft asks for no capture, so these keep testing the search
        // request's own lifecycle.
        newGameDraftProvider.overrideWith(_OffDraft.new),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const MatchmakingPage(),
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump();
}

/// Replaces the page with an empty screen, disposing its hooks while the
/// in-flight request is still outstanding.
Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
  await tester.pump();
}

const _user = User(
  id: 1,
  email: 'winged004@example.com',
  nickname: 'winged004',
);

/// An unrecorded draft, fixed for the test rather than seeded from the region.
class _OffDraft extends NewGameDraft {
  @override
  Game build() => Game.defaults().copyWith(recordable: false);
}

/// A repository whose search never answers until the test says so.
class _SlowRepository
    implements MatchmakingRepository, MatchmakingUpdatesRepository {
  final _search = Completer<MatchmakingState>();
  final _pushes = StreamController<MatchmakingState>.broadcast();

  void complete() => _search.complete(MatchmakingState.idle);

  void fail() => _search.completeError(Exception('rejected'));

  @override
  Future<MatchmakingState> startSearch(Game draft, {bool? screenCapable}) =>
      _search.future;

  @override
  Future<MatchmakingState> current() async => MatchmakingState.idle;

  @override
  Stream<MatchmakingState> watchState(int userId) => _pushes.stream;

  @override
  Future<MatchmakingState> accept(String pairingId) async =>
      MatchmakingState.idle;

  @override
  Future<MatchmakingState> decline(String pairingId) async =>
      MatchmakingState.idle;

  @override
  Future<MatchmakingState> cancelSearch() async => MatchmakingState.idle;
}
