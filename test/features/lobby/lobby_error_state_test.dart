import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby_filter.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_board.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/lobby_status.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';

/// Fails every read, and counts how many were attempted — a retry is only
/// real if it puts another request on the wire.
class _FailingRepository implements LobbyRepository {
  var fetches = 0;

  @override
  Future<Lobby> getGames({
    LobbyStatus? status,
    String? owner,
    int? pageNumber,
    int? pageSize,
    LobbySorting? sorting,
    LobbyFilter? filter,
  }) async {
    fetches++;

    throw Exception('offline');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

/// Deliberately does NOT override `lobbyProvider`: the retry invalidates the
/// controller, and it is the stream's dependency on it that turns that into a
/// refetch. Overriding the stream would cut exactly the wire under test.
///
/// The controller fails before the stream reaches its STOMP subscriptions, so
/// no socket is involved.
Future<_FailingRepository> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1100, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  final repository = _FailingRepository();

  await tester.pumpWidget(
    ProviderScope(
      // The app retries failed builds (main.dart), so a transient error spends
      // a while as a spinner before it settles. This test is about what the
      // board shows once it HAS settled, so nothing is retried here.
      retry: (_, _) => null,
      overrides: [
        authorizedDioProvider.overrideWith((ref) => Dio()),
        lobbyRepositoryProvider.overrideWith((ref) => repository),
        currentUserProvider.overrideWith((ref) async => null),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: LobbyBoard(balance: 100, onAddFunds: (_) {}),
            ),
          ),
        ),
      ),
    ),
  );

  // The failure travels controller future -> stream -> board across several
  // microtask hops. pumpAndSettle is not an option: the loading spinner never
  // stops animating, so it would time out instead of settling.
  await _flush(tester);

  return repository;
}

Future<void> _flush(WidgetTester tester) async {
  for (final _ in Iterable<int>.generate(5)) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  final board = t.lobby.board;

  testWidgets('a lobby that failed to load offers a way out', (tester) async {
    await _pump(tester);

    expect(find.text(board.loadError), findsOneWidget);
    // It used to be this line of text and nothing else — a dead end whose only
    // exit was reloading the page.
    expect(find.text(board.retry), findsOneWidget);
  });

  testWidgets('the retry refetches the lobby', (tester) async {
    final repository = await _pump(tester);

    final before = repository.fetches;

    await tester.tap(find.text(board.retry));
    await _flush(tester);

    expect(repository.fetches, greaterThan(before));
  });
}
